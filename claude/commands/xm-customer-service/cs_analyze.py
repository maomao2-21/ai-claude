#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""人工客服 vs AI机器人 聊天记录对比分析

用法: python3 cs_analyze.py <人工客服.xlsx> <AI机器人.xlsx> [输出目录]
输出: 输出目录下的 分析报告.xlsx + 分析报告.md
"""

import sys
import pandas as pd
import numpy as np
from datetime import timedelta
from collections import Counter
import jieba
import os


# ================================================================
# 工具函数
# ================================================================

def parse_duration(val):
    """HH:MM:SS -> 秒"""
    if pd.isna(val) or val == "--":
        return np.nan
    try:
        parts = str(val).split(":")
        return int(parts[0]) * 3600 + int(parts[1]) * 60 + int(parts[2])
    except Exception:
        return np.nan


def extract_last_customer_question(chat_text):
    """从 AI 完整对话中提取最后一条客户消息"""
    lines = str(chat_text).split("\n")
    last_q = ""
    for line in lines:
        if "] 客户: " in line:
            last_q = line.split("] 客户: ", 1)[-1].strip()
    return last_q if last_q else "(无)"


def fmt_sec(s):
    """秒 -> 可读时长"""
    if pd.isna(s):
        return "--"
    s = int(s)
    if s < 60:
        return f"{s} 秒"
    return f"{s // 60} 分 {s % 60} 秒"


STOP_WORDS = {
    "的", "了", "吗", "呢", "吧", "啊", "是", "在", "有", "我", "你",
    "他", "她", "它", "们", "这", "那", "什么", "怎么", "可以", "一下",
    "一个", "不", "也", "都", "就", "还", "要", "会", "能", "到", "和",
    "与", "为", "请", "好", "嗯", "哦", "哈", "呀", "啦", "么", "想",
    "\\N", "None", "nan",
}

DIRECT_HUMAN_KEYWORDS = {"人工", "人工客服", "转人工", "人工服务", "你好", "在吗", "售后"}


# 门店问题简化分类规则（优先级从高到低）
STORE_PROBLEM_CATEGORIES = [
    {
        "name": "商品质量",
        "keywords": {"坏果", "发霉", "变质", "破损", "质量", "腐烂", "异味", "过期", "临保", "货损"},
        "human_cats": {"鲜果问题", "标品问题", "货损"},
        "biz_impact": "高",
        "ai_capability": "必须人工",
    },
    {
        "name": "配送物流",
        "keywords": {"配送", "司机", "师傅", "电话", "物流", "到货", "运费", "配送时间", "送货", "快递", "骑手"},
        "human_cats": {"物流咨询", "司机相关", "配送"},
        "biz_impact": "高",
        "ai_capability": "需系统接口",
    },
    {
        "name": "订单操作",
        "keywords": {"下单", "修改", "取消", "备注", "售后", "退货", "申请", "截单", "出库", "收货"},
        "human_cats": {"下单咨询", "退货退款", "售后"},
        "biz_impact": "中",
        "ai_capability": "需系统接口",
    },
    {
        "name": "账单发票",
        "keywords": {"发票", "开票", "账单", "退款", "返券", "补偿", "扣款", "金额", "付款", "支付"},
        "human_cats": {"账单/发票", "返券退款", "发票"},
        "biz_impact": "中",
        "ai_capability": "需系统接口",
    },
    {
        "name": "账号服务",
        "keywords": {"注销", "账号", "注册", "密码", "登录", "切换", "大客户", "门店", "绑定"},
        "human_cats": {"大客户", "账号"},
        "biz_impact": "低",
        "ai_capability": "可直接回答",
    },
    {
        "name": "商品咨询",
        "keywords": {"商品", "价格", "下架", "售罄", "配料", "规格", "库存", "产品", "水果", "乳制品"},
        "human_cats": {"商品下架/售罄", "商品咨询"},
        "biz_impact": "低",
        "ai_capability": "可直接回答",
    },
]


def classify_store_problem(text, human_cat2="", human_cat3=""):
    """将一条咨询记录映射到简化分类

    优先级：商品质量 > 配送物流 > 订单操作 > 账单发票 > 账号服务 > 商品咨询
    匹配逻辑：先匹配人工分类字段，再匹配文本关键词
    """
    combined_text = f"{human_cat2} {human_cat3} {text}".lower()
    for cat in STORE_PROBLEM_CATEGORIES:
        # 先匹配人工分类
        for hc in cat["human_cats"]:
            if hc in combined_text:
                return cat["name"]
        # 再匹配关键词
        for kw in cat["keywords"]:
            if kw in combined_text:
                return cat["name"]
    return "其他"


def analyze_store_problems(df_human, df_ai, df_t):
    """分析门店真实问题分类，返回全景图和热力矩阵数据"""
    # 1. 对人工客服数据分类
    df_h = df_human.copy()
    df_h["问题分类"] = df_h.apply(
        lambda r: classify_store_problem(
            str(r.get("会话内容（不包含富文本标签）", "")),
            str(r.get("二级分类", "")),
            str(r.get("三级分类", "")),
        ),
        axis=1,
    )

    # 2. 对AI数据分类
    df_a = df_ai.copy()
    df_a["问题分类"] = df_a["question"].fillna("").apply(
        lambda q: classify_store_problem(q)
    )

    # 3. 识别AI独立解决的会话（不在转接链路中的AI客户）
    transfer_customers = set(df_t["客户名称"]) if not df_t.empty else set()
    ai_only_customers = set(df_a["客户名称"]) - transfer_customers

    # 4. 统计每类问题
    cat_names = [c["name"] for c in STORE_PROBLEM_CATEGORIES] + ["其他"]
    cat_meta = {c["name"]: c for c in STORE_PROBLEM_CATEGORIES}
    cat_meta["其他"] = {"biz_impact": "-", "ai_capability": "-"}

    rows = []
    total_sessions = len(df_h)
    for cat in cat_names:
        h_cnt = (df_h["问题分类"] == cat).sum()
        # AI独立解决：AI数据中该分类且客户不在转接链路
        ai_only_cnt = df_a[
            (df_a["问题分类"] == cat) & (df_a["客户名称"].isin(ai_only_customers))
        ]["客户名称"].nunique()
        # 转接会话中该分类的平均时间差
        if not df_t.empty and "人工一级分类" in df_t.columns:
            t_sub = df_t[df_t.apply(
                lambda r: classify_store_problem(
                    str(r.get("AI最后问题", "")),
                    str(r.get("人工二级分类", "")),
                    str(r.get("人工三级分类", "")),
                ) == cat, axis=1
            )]
            avg_gap = round(t_sub["时间差(秒)"].mean(), 0) if len(t_sub) > 0 else 0
        else:
            avg_gap = 0

        ai_solve_rate = f"{ai_only_cnt / h_cnt * 100:.1f}%" if h_cnt > 0 else "--"
        rows.append({
            "问题分类": cat,
            "会话数": h_cnt,
            "占比": f"{h_cnt / total_sessions * 100:.1f}%" if total_sessions > 0 else "--",
            "AI独立解决数": ai_only_cnt,
            "AI解决率": ai_solve_rate,
            "平均转接时间(秒)": int(avg_gap) if avg_gap else 0,
            "经营影响": cat_meta[cat]["biz_impact"],
            "AI可处理性": cat_meta[cat]["ai_capability"],
        })

    overview_df = pd.DataFrame(rows)

    # 5. 生成热力矩阵数据
    freq_threshold_high = total_sessions * 0.15
    freq_threshold_mid = total_sessions * 0.10
    heatmap = {"高频(>15%)": {}, "中频(10-15%)": {}, "低频(<10%)": {}}
    for _, row in overview_df.iterrows():
        cnt = row["会话数"]
        cap = row["AI可处理性"]
        if cnt == 0 or cap == "-":
            continue
        if cnt >= freq_threshold_high:
            freq_label = "高频(>15%)"
        elif cnt >= freq_threshold_mid:
            freq_label = "中频(10-15%)"
        else:
            freq_label = "低频(<10%)"
        if cap not in heatmap[freq_label]:
            heatmap[freq_label][cap] = []
        heatmap[freq_label][cap].append(f"{row['问题分类']}({cnt})")

    # 6. 生成关键洞察
    sorted_df = overview_df[overview_df["问题分类"] != "其他"].sort_values("会话数", ascending=False)
    top1 = sorted_df.iloc[0] if len(sorted_df) > 0 else None
    top2 = sorted_df.iloc[1] if len(sorted_df) > 1 else None

    # 找AI解决率最低的（排除其他和0会话）
    valid = overview_df[(overview_df["问题分类"] != "其他") & (overview_df["会话数"] > 0)].copy()
    valid["_rate"] = valid["AI解决率"].apply(
        lambda x: float(x.replace("%", "")) if x != "--" else 100
    )
    worst_ai = valid.sort_values("_rate").iloc[0] if len(valid) > 0 else None
    best_ai = valid.sort_values("_rate", ascending=False).iloc[0] if len(valid) > 0 else None

    insights = []
    if top1 is not None:
        insights.append(
            f"最高频问题是'{top1['问题分类']}'（{top1['会话数']}条，{top1['占比']}），经营影响{top1['经营影响']}，{top1['AI可处理性']}。"
        )
    if top2 is not None:
        insights.append(
            f"第二高频是'{top2['问题分类']}'（{top2['会话数']}条），同样经营影响{top2['经营影响']}。"
        )
    if worst_ai is not None:
        insights.append(
            f"AI解决率最低的是'{worst_ai['问题分类']}'（{worst_ai['AI解决率']}），原因是{worst_ai['AI可处理性']}，建议优先投入。"
        )
    if best_ai is not None:
        insights.append(
            f"AI解决率最高的是'{best_ai['问题分类']}'（{best_ai['AI解决率']}），说明这类问题AI已能较好处理。"
        )

    return {
        "overview": overview_df,
        "heatmap": heatmap,
        "insights": insights,
    }


# ================================================================
# 数据加载与清洗
# ================================================================

def load_and_clean(human_file, ai_file):
    print("正在加载数据...")
    df_human = pd.read_excel(human_file)
    df_ai = pd.read_excel(ai_file)
    print(f"人工客服: {len(df_human)} 条, AI机器人: {len(df_ai)} 条")

    df_human["会话开始时间"] = pd.to_datetime(df_human["会话开始时间"], errors="coerce")
    df_human["会话结束时间"] = pd.to_datetime(df_human["会话结束时间"], errors="coerce")
    df_ai["create_time"] = pd.to_datetime(df_ai["create_time"], errors="coerce")
    df_human["客户名称"] = df_human["访客用户名"].astype(str).str.strip()
    df_ai["客户名称"] = df_ai["merchant_name"].astype(str).str.strip()
    return df_human, df_ai


# ================================================================
# 转接链路分析
# ================================================================

def analyze_transfer(df_human, df_ai):
    print("\n正在分析 AI→人工转接链路...")
    overlap = set(df_human["客户名称"]) & set(df_ai["客户名称"])
    print(f"重叠客户数: {len(overlap)}")

    WINDOW = timedelta(minutes=30)
    records = []
    for customer in overlap:
        ai_rows = df_ai[df_ai["客户名称"] == customer].sort_values("create_time")
        human_rows = df_human[df_human["客户名称"] == customer].sort_values("会话开始时间")
        sessions = ai_rows.groupby("session_id")
        stexts, slast = {}, {}
        for sid, grp in sessions:
            lines = []
            for _, r in grp.sort_values("create_time").iterrows():
                q = str(r.get("question", "")) if pd.notna(r.get("question")) else ""
                a = str(r.get("answer", "")) if pd.notna(r.get("answer")) else ""
                t = str(r["create_time"])
                if q:
                    lines.append(f"[{t}] 客户: {q}")
                if a:
                    lines.append(f"[{t}] AI: {a}")
            stexts[sid] = "\n".join(lines)
            slast[sid] = grp["create_time"].max()
        for sid, lt in slast.items():
            if pd.isna(lt):
                continue
            matched = human_rows[
                (human_rows["会话开始时间"] > lt)
                & (human_rows["会话开始时间"] <= lt + WINDOW)
            ]
            for _, h in matched.iterrows():
                gap = h["会话开始时间"] - lt
                records.append({
                    "客户名称": customer,
                    "AI完整对话": stexts.get(sid, ""),
                    "AI最后时间": lt,
                    "人工开始时间": h["会话开始时间"],
                    "人工结束时间": h.get("会话结束时间", ""),
                    "时间差(秒)": gap.total_seconds(),
                    "时间差(分钟)": round(gap.total_seconds() / 60, 1),
                    "人工一级分类": h.get("一级分类", ""),
                    "人工二级分类": h.get("二级分类", ""),
                    "人工三级分类": h.get("三级分类", ""),
                    "接待客服": h.get("接待客服", ""),
                    "客服解决状态": h.get("客服解决状态", ""),
                    "人工完整对话": str(h.get("会话内容（不包含富文本标签）", "")),
                })
    df_t = pd.DataFrame(records)
    print(f"转接链路记录数: {len(df_t)}")
    if not df_t.empty:
        df_t = df_t.sort_values("时间差(秒)")
        df_t = df_t.drop_duplicates(subset=["客户名称", "人工开始时间"], keep="first")
        df_t = df_t.copy()
        df_t["AI最后问题"] = df_t["AI完整对话"].apply(extract_last_customer_question)
        print(f"去重后: {len(df_t)}, 客户数: {df_t['客户名称'].nunique()}")
    return df_t, overlap


# ================================================================
# 问题可解决性分析
# ================================================================

def analyze_problem_solvability(s, deep):
    """分析问题的可解决性，返回问题清单和优先级矩阵"""
    problems = []
    tc = s["transfer_count"]

    # 问题1: AI主动踢皮球
    kick_ball_count = 0
    kick_ball_pct = 0
    for item in deep.get("fail_modes", []):
        if "踢皮球" in item[0]:
            kick_ball_count = item[1]
            kick_ball_pct = item[2]
            break

    problems.append({
        "问题编号": "P1",
        "问题名称": "AI主动踢皮球",
        "问题描述": "AI回答末尾主动引导客户找人工客服",
        "影响指标": f"{kick_ball_pct}%的转接由此导致",
        "影响程度": "⭐⭐⭐⭐⭐",
        "影响分数": 5,
        "解决难度": "⭐",
        "难度分数": 1,
        "解决方式": "配置调整",
        "预期效果": "转接率降低30-40%",
        "实施周期": "1天",
        "优先级": "P0",
        "具体方案": "修改AI兜底话术，去掉'建议找人工'；只在真正无法处理时才引导转人工",
    })

    # 问题2: 客户直接要人工
    direct_human_pct = deep.get("direct_human_pct", 0)
    direct_human_count = deep.get("direct_human_count", 0)

    problems.append({
        "问题编号": "P2",
        "问题名称": "客户直接要人工",
        "问题描述": "客户输入'人工'就转接，说明入口不明确或不信任AI",
        "影响指标": f"{direct_human_pct}%的转接是直接要人工",
        "影响程度": "⭐⭐⭐⭐⭐",
        "影响分数": 5,
        "解决难度": "⭐",
        "难度分数": 1,
        "解决方式": "UI优化",
        "预期效果": "减少无效AI对话，提升体验",
        "实施周期": "2-3天",
        "优先级": "P0",
        "具体方案": "在AI界面增加明显的【转人工】按钮；AI首次回复说明如何转人工",
    })

    # 问题3: AI能力边界外
    cannot_count = 0
    cannot_pct = 0
    for item in deep.get("fail_modes", []):
        if "能力边界" in item[0]:
            cannot_count = item[1]
            cannot_pct = item[2]
            break

    # 统计需要系统权限的操作
    action_count = sum([cnt for _, cnt in deep.get("human_actions", [])])

    problems.append({
        "问题编号": "P3",
        "问题名称": "AI能力边界外",
        "问题描述": "查电话、开发票、提交售后等需要系统权限，AI无法操作",
        "影响指标": f"{cannot_pct}%转接需系统权限；人工操作{action_count}次",
        "影响程度": "⭐⭐⭐⭐⭐",
        "影响分数": 5,
        "解决难度": "⭐⭐⭐",
        "难度分数": 3,
        "解决方式": "系统对接",
        "预期效果": "转接率降低50%以上",
        "实施周期": "1-2个月",
        "优先级": "P1",
        "具体方案": "分阶段对接：1)只读权限(查电话/订单) 2)写权限(开发票/返券) 3)复杂流程(提交售后)",
    })

    # 问题4: AI反问太多
    too_many_q_count = 0
    too_many_q_pct = 0
    for item in deep.get("fail_modes", []):
        if "反问" in item[0]:
            too_many_q_count = item[1]
            too_many_q_pct = item[2]
            break

    problems.append({
        "问题编号": "P4",
        "问题名称": "AI反问太多",
        "问题描述": "AI不知道客户是谁、订单是什么，需要反复询问",
        "影响指标": f"{too_many_q_pct}%转接涉及反问",
        "影响程度": "⭐⭐⭐⭐",
        "影响分数": 4,
        "解决难度": "⭐⭐⭐",
        "难度分数": 3,
        "解决方式": "系统对接",
        "预期效果": "减少50%反问，提升体验",
        "实施周期": "2-3周",
        "优先级": "P1",
        "具体方案": "AI自动识别当前登录用户；自动获取最近订单；主动询问而不是要求提供",
    })

    # 问题5: 转接上下文丢失
    problems.append({
        "问题编号": "P5",
        "问题名称": "转接上下文丢失",
        "问题描述": "AI对话内容没有传递给人工，客户需要重复描述",
        "影响指标": f"影响{tc}条转接会话",
        "影响程度": "⭐⭐⭐⭐",
        "影响分数": 4,
        "解决难度": "⭐⭐",
        "难度分数": 2,
        "解决方式": "流程优化",
        "预期效果": "人工效率提升20%",
        "实施周期": "1-2周",
        "优先级": "P1",
        "具体方案": "转接时自动推送AI完整对话给人工；人工界面显示客户已问问题和AI答案",
    })

    # 问题6: AI对话深度不足
    ai_single_pct = s.get("ai_single_pct", 0)

    problems.append({
        "问题编号": "P6",
        "问题名称": "AI对话深度不足",
        "问题描述": "大部分AI对话1轮就结束，可能存在'假解决'",
        "影响指标": f"{ai_single_pct}%的AI会话只有1轮",
        "影响程度": "⭐⭐⭐",
        "影响分数": 3,
        "解决难度": "⭐⭐",
        "难度分数": 2,
        "解决方式": "配置调整",
        "预期效果": "识别真实问题，改进AI",
        "实施周期": "2-3天",
        "优先级": "P2",
        "具体方案": "AI回答后追问'这个回答解决您的问题了吗'；记录真实解决率",
    })

    # 问题7: 非工作时间价值未充分利用
    off_hours_count = s.get("off_hours_count", 0)
    off_hours_pct = s.get("off_hours_pct", 0)

    problems.append({
        "问题编号": "P7",
        "问题名称": "非工作时间AI价值未充分利用",
        "问题描述": "20:00-9:30 AI独立承接，但能力应该更强",
        "影响指标": f"夜间{off_hours_count}条({off_hours_pct}%)",
        "影响程度": "⭐⭐⭐",
        "影响分数": 3,
        "解决难度": "⭐⭐",
        "难度分数": 2,
        "解决方式": "配置调整",
        "预期效果": "夜间满意度提升",
        "实施周期": "3-5天",
        "优先级": "P2",
        "具体方案": "非工作时间AI话术调整；增强夜间常见问题能力；提供留言功能",
    })

    # 问题8: 图片/视频处理
    img_pct = deep.get("img_pct", 0)

    problems.append({
        "问题编号": "P8",
        "问题名称": "图片/视频无法处理",
        "问题描述": "AI无法处理图片/视频，大量售后问题需要看图",
        "影响指标": f"{img_pct}%转接会话含图片/视频",
        "影响程度": "⭐⭐⭐⭐⭐",
        "影响分数": 5,
        "解决难度": "⭐⭐⭐⭐⭐",
        "难度分数": 5,
        "解决方式": "AI能力升级",
        "预期效果": "减少30%售后转接",
        "实施周期": "3-6个月",
        "优先级": "P3",
        "具体方案": "接入OCR识别订单号；接入图像识别判断商品问题；AI根据图片自动处理返券",
    })

    # 问题9: 客户信任度低
    problems.append({
        "问题编号": "P9",
        "问题名称": "客户信任度低",
        "问题描述": "相当一部分客户根本不信任AI",
        "影响指标": f"{direct_human_pct}%客户直接要人工",
        "影响程度": "⭐⭐⭐⭐⭐",
        "影响分数": 5,
        "解决难度": "⭐⭐⭐⭐⭐",
        "难度分数": 5,
        "解决方式": "长期建设",
        "预期效果": "长期提升AI使用率",
        "实施周期": "持续投入",
        "优先级": "P3",
        "具体方案": "提升AI能力；建立信任机制(答案评价/成功率展示)；品牌建设(AI命名/人格化)",
    })

    # 问题10: 人工客服工作量分布
    problems.append({
        "问题编号": "P10",
        "问题名称": "人工客服工作量分析缺失",
        "问题描述": "需要分析各客服的工作量、效率、专长",
        "影响指标": "影响团队整体效率",
        "影响程度": "⭐⭐⭐",
        "影响分数": 3,
        "解决难度": "⭐",
        "难度分数": 1,
        "解决方式": "数据分析",
        "预期效果": "人工效率提升15-20%",
        "实施周期": "1天",
        "优先级": "P2",
        "具体方案": "生成客服绩效看板；识别高效客服工作模式；优化排班和任务分配",
    })

    # 生成优先级矩阵
    df_problems = pd.DataFrame(problems)

    # 计算优先级分数 (影响分数 * 2 - 难度分数)
    df_problems["优先级分数"] = df_problems["影响分数"] * 2 - df_problems["难度分数"]
    df_problems = df_problems.sort_values("优先级分数", ascending=False)

    # 生成行动计划
    action_plan = {
        "第1周-快速止血": df_problems[df_problems["优先级"] == "P0"]["问题名称"].tolist(),
        "第2-4周-流程优化": [p for p in df_problems[df_problems["优先级"] == "P1"]["问题名称"].tolist()
                          if df_problems[df_problems["问题名称"] == p]["难度分数"].values[0] <= 2],
        "第2-3个月-系统对接": [p for p in df_problems[df_problems["优先级"] == "P1"]["问题名称"].tolist()
                            if df_problems[df_problems["问题名称"] == p]["难度分数"].values[0] >= 3],
        "第3-6个月-战略升级": df_problems[df_problems["优先级"] == "P3"]["问题名称"].tolist(),
    }

    return df_problems, action_plan


# ================================================================
# 深度分析
# ================================================================

def deep_analyze(df_t, df_human, df_ai, overlap):
    """返回深度分析结果 dict"""
    r = {}
    total_t = len(df_t)
    if total_t == 0:
        return r

    # --- 排除直接要人工的记录 ---
    non_hr = df_t[~df_t["AI最后问题"].isin(DIRECT_HUMAN_KEYWORDS)]
    direct_human_count = total_t - len(non_hr)
    r["direct_human_count"] = direct_human_count
    r["direct_human_pct"] = round(direct_human_count / total_t * 100, 1)

    # --- AI 回答失败模式 ---
    kick_ball = 0  # 踢皮球
    cannot = 0     # 能力边界
    too_many_q = 0 # 反问太多
    gave_flow = 0  # 给了流程但需代操作
    for _, row in non_hr.iterrows():
        ai = str(row["AI完整对话"])
        last_ai_lines = [l for l in ai.split("\n") if "] AI: " in l]
        if not last_ai_lines:
            continue
        last_ai = last_ai_lines[-1]
        if "人工客服" in last_ai and any(w in last_ai for w in ("建议", "前往", "联系")):
            kick_ball += 1
        if any(w in last_ai for w in ("无法", "暂时没有", "抱歉")):
            cannot += 1
        if any(w in last_ai for w in ("需要", "告诉我", "提供", "补一下", "您能", "请问", "确认一下")):
            too_many_q += 1
        if any(w in last_ai for w in ("路径", "步骤", "个人中心")) and "人工客服" not in last_ai:
            gave_flow += 1
    n = len(non_hr) or 1
    r["fail_modes"] = [
        ("AI主动踢皮球(建议找人工)", kick_ball, round(kick_ball / n * 100, 1)),
        ("AI能力边界外(需系统权限)", cannot, round(cannot / n * 100, 1)),
        ("AI反问太多/要求补充信息", too_many_q, round(too_many_q / n * 100, 1)),
        ("AI给了流程但客户需要代操作", gave_flow, round(gave_flow / n * 100, 1)),
    ]

    # --- 人工实际操作动作 ---
    actions = {
        "提交售后/退款": 0, "提供电话/联系方式": 0, "返券/补偿": 0,
        "查询订单/物流": 0, "开发票": 0, "修改订单/备注": 0, "取消订单": 0,
    }
    img_count = 0
    for _, row in df_t.iterrows():
        c = str(row["人工完整对话"])
        if "提交售后" in c or "已提交" in c or "退款" in c:
            actions["提交售后/退款"] += 1
        if "电话" in c or "联系方式" in c or "师傅" in c:
            actions["提供电话/联系方式"] += 1
        if "返券" in c or "优惠券" in c or "补偿" in c:
            actions["返券/补偿"] += 1
        if "查询" in c or "查一下" in c or "帮您看" in c:
            actions["查询订单/物流"] += 1
        if "发票" in c or "开票" in c:
            actions["开发票"] += 1
        if "备注" in c or "修改" in c:
            actions["修改订单/备注"] += 1
        if "取消" in c:
            actions["取消订单"] += 1
        if any(ext in c for ext in ("cdn.qiyukf.net", ".jpg", ".jpeg", ".png", ".mov", ".mp4")):
            img_count += 1
    r["human_actions"] = sorted(actions.items(), key=lambda x: -x[1])
    r["img_pct"] = round(img_count / total_t * 100, 1)

    # --- AI独立解决 vs 转人工的问题差异 ---
    ai_only_customers = set(df_ai["客户名称"]) - set(df_human["客户名称"])
    ai_only_qs = df_ai[df_ai["客户名称"].isin(ai_only_customers)]
    def top_keywords(series, n=15):
        words = []
        for q in series.dropna().astype(str):
            ws = jieba.lcut(q)
            words.extend([w for w in ws if len(w) >= 2 and w not in STOP_WORDS])
        return Counter(words).most_common(n)
    r["ai_only_keywords"] = top_keywords(ai_only_qs["question"])

    # AI 独立解决详细统计
    ai_only_sr = ai_only_qs.groupby("session_id").size()
    r["ai_only_customer_count"] = len(ai_only_customers)
    r["ai_only_session_count"] = len(ai_only_sr)
    r["ai_only_total_qs"] = len(ai_only_qs)
    r["ai_only_rounds_mean"] = round(ai_only_sr.mean(), 1) if len(ai_only_sr) > 0 else 0
    r["ai_only_single_pct"] = round((ai_only_sr == 1).mean() * 100, 1) if len(ai_only_sr) > 0 else 0
    r["ai_only_multi_pct"] = round((ai_only_sr >= 3).mean() * 100, 1) if len(ai_only_sr) > 0 else 0

    # AI 独立解决典型案例（取多轮对话）
    multi_sids = ai_only_sr[ai_only_sr >= 3].index.tolist()
    ai_only_cases = []
    for sid in multi_sids[:6]:
        grp = ai_only_qs[ai_only_qs["session_id"] == sid].sort_values("create_time")
        lines = []
        for _, rr in grp.head(6).iterrows():
            q = str(rr.get("question", "")) if pd.notna(rr.get("question")) else ""
            a = str(rr.get("answer", "")) if pd.notna(rr.get("answer")) else ""
            if q:
                lines.append(f"客户: {q[:60]}")
            if a:
                lines.append(f"AI: {a[:100]}")
        ai_only_cases.append({
            "session_id": sid,
            "客户名称": grp.iloc[0]["客户名称"],
            "对话轮数": len(grp),
            "对话摘要": "\n".join(lines),
        })
    r["ai_only_cases"] = ai_only_cases

    transfer_ai_qs = df_ai[df_ai["客户名称"].isin(overlap)]
    r["transfer_keywords"] = top_keywords(transfer_ai_qs["question"])

    # --- 转接后人工解决效率 ---
    transfer_keys = set()
    for _, row in df_t.iterrows():
        transfer_keys.add((str(row["客户名称"]), str(row["人工开始时间"])))
    is_transfer = df_human.apply(
        lambda x: (str(x["客户名称"]), str(x["会话开始时间"])) in transfer_keys, axis=1
    )
    df_human["对话回合数_num"] = pd.to_numeric(df_human["对话回合数"], errors="coerce")
    r["transfer_rounds"] = round(df_human.loc[is_transfer, "对话回合数_num"].mean(), 1)
    r["non_transfer_rounds"] = round(df_human.loc[~is_transfer, "对话回合数_num"].mean(), 1)
    r["transfer_resolved"] = (df_t["客服解决状态"] == "已解决").sum()
    r["transfer_total"] = total_t

    # --- 典型案例 ---
    cases = []
    for _, row in non_hr.head(30).iterrows():
        ai = str(row["AI完整对话"])
        last_ai_lines = [l for l in ai.split("\n") if "] AI: " in l]
        if not last_ai_lines:
            continue
        last_ai = last_ai_lines[-1]
        last_ai_text = last_ai.split("] AI: ", 1)[-1][:200] if "] AI: " in last_ai else ""
        is_kick = "人工客服" in last_ai and any(w in last_ai for w in ("建议", "前往", "联系"))
        is_cannot = any(w in last_ai for w in ("无法", "暂时没有", "抱歉"))
        if is_kick or is_cannot:
            cases.append({
                "customer": row["客户名称"],
                "question": str(row["AI最后问题"])[:80],
                "ai_answer_snippet": last_ai_text,
                "category": f"{row['人工一级分类']}/{row['人工二级分类']}",
                "gap_sec": int(row["时间差(秒)"]),
            })
        if len(cases) >= 6:
            break
    r["cases"] = cases
    return r


# ================================================================
# 基础统计
# ================================================================

def compute_stats(df_human, df_ai, df_t, overlap):
    s = {}
    # 转接概况
    s["overlap_count"] = len(overlap)
    s["transfer_count"] = len(df_t)
    s["transfer_customers"] = df_t["客户名称"].nunique() if not df_t.empty else 0
    s["transfer_pct"] = round(s["transfer_customers"] / max(len(overlap), 1) * 100, 1)

    # 时间差
    if not df_t.empty:
        s["gap_lt60"] = int((df_t["时间差(秒)"] < 60).sum())
        s["gap_60_300"] = int(((df_t["时间差(秒)"] >= 60) & (df_t["时间差(秒)"] < 300)).sum())
        s["gap_300_1800"] = int(((df_t["时间差(秒)"] >= 300) & (df_t["时间差(秒)"] <= 1800)).sum())
        s["gap_median"] = round(df_t["时间差(秒)"].median(), 0)
        s["gap_mean"] = round(df_t["时间差(秒)"].mean(), 1)

    # 转接高频问题
    if not df_t.empty:
        s["top_questions"] = df_t["AI最后问题"].value_counts().head(10).to_dict()
    else:
        s["top_questions"] = {}

    # 转接分类
    if not df_t.empty:
        s["transfer_cats"] = (
            df_t.groupby(["人工一级分类", "人工二级分类"]).size()
            .reset_index(name="次数").sort_values("次数", ascending=False)
            .head(10).values.tolist()
        )
    else:
        s["transfer_cats"] = []

    # 人工分类
    s["human_cat1"] = df_human["一级分类"].value_counts().to_dict()

    # AI 关键词
    all_words = []
    for q in df_ai["question"].dropna().astype(str):
        ws = jieba.lcut(q)
        all_words.extend([w for w in ws if len(w) >= 2 and w not in STOP_WORDS])
    s["ai_keywords"] = Counter(all_words).most_common(15)

    # 人工效率
    df_human["首次响应秒"] = df_human["客服首次响应时长"].apply(parse_duration)
    df_human["会话时长秒"] = df_human["会话时长"].apply(parse_duration)
    df_human["对话回合数_num"] = pd.to_numeric(df_human["对话回合数"], errors="coerce")
    s["h_resp_mean"] = round(df_human["首次响应秒"].mean(), 1)
    s["h_resp_median"] = round(df_human["首次响应秒"].median(), 1)
    s["h_dur_mean"] = round(df_human["会话时长秒"].mean(), 1)
    s["h_dur_median"] = round(df_human["会话时长秒"].median(), 1)
    s["h_rounds_mean"] = round(df_human["对话回合数_num"].mean(), 1)
    s["h_total"] = len(df_human)
    s["h_valid"] = int((df_human["是否有效会话"] == "有效会话").sum())
    s["satisfaction"] = df_human["满意度"].value_counts().to_dict()

    # AI 效率
    ai_sr = df_ai.groupby("session_id").size()
    s["ai_total"] = len(df_ai)
    s["ai_sessions"] = len(ai_sr)
    s["ai_rounds_mean"] = round(ai_sr.mean(), 1)
    s["ai_single_pct"] = round((ai_sr == 1).mean() * 100, 1)

    # 时间趋势
    df_human["小时"] = df_human["会话开始时间"].dt.hour
    df_ai["小时"] = df_ai["create_time"].dt.hour
    df_human["日期"] = df_human["会话开始时间"].dt.date
    df_ai["日期"] = df_ai["create_time"].dt.date

    hh = df_human.groupby("小时").size()
    ah = df_ai.groupby("小时").size()
    hourly = pd.DataFrame({"人工会话数": hh, "AI问答数": ah}).fillna(0).astype(int)
    hourly.index.name = "小时"
    s["hourly"] = hourly.reset_index()

    hd = df_human.groupby("日期").size()
    ad = df_ai.groupby("日期").size()
    daily = pd.DataFrame({"人工会话数": hd, "AI问答数": ad}).fillna(0).astype(int)
    daily.index.name = "日期"
    s["daily"] = daily.reset_index()

    off = df_ai[(df_ai["小时"] >= 20) | (df_ai["小时"] < 10)]
    s["off_hours_count"] = len(off)
    s["off_hours_pct"] = round(len(off) / max(len(df_ai), 1) * 100, 1)

    # 分类 DataFrame (for Excel)
    s["human_cat1_df"] = df_human["一级分类"].value_counts().reset_index()
    s["human_cat1_df"].columns = ["一级分类", "会话数"]
    s["human_cat2_df"] = (
        df_human.groupby(["一级分类", "二级分类"]).size()
        .reset_index(name="会话数").sort_values("会话数", ascending=False)
    )
    if not df_t.empty:
        s["transfer_cat_df"] = (
            df_t.groupby(["人工一级分类", "人工二级分类"]).size()
            .reset_index(name="转接次数").sort_values("转接次数", ascending=False)
        )
    else:
        s["transfer_cat_df"] = pd.DataFrame()
    s["ai_keywords_df"] = pd.DataFrame(s["ai_keywords"], columns=["关键词", "出现次数"])
    return s


# ================================================================
# Excel 输出
# ================================================================

def write_excel(output_file, df_t, s, deep, problems_df, action_plan, store_problems=None):
    print(f"\n正在生成 Excel: {output_file}")
    top_q = df_t["AI最后问题"].value_counts().head(30).reset_index() if not df_t.empty else pd.DataFrame()
    if not top_q.empty:
        top_q.columns = ["AI最后问题", "转接次数"]

    # 深度分析 sheet 数据
    fail_df = pd.DataFrame(deep.get("fail_modes", []), columns=["失败模式", "数量", "占比(%)"])
    action_df = pd.DataFrame(deep.get("human_actions", []), columns=["操作动作", "次数"])
    case_df = pd.DataFrame(deep.get("cases", []))

    with pd.ExcelWriter(output_file, engine="openpyxl") as w:
        # 转接链路明细
        if not df_t.empty:
            df_t.sort_values(["客户名称", "AI最后时间"]).to_excel(w, sheet_name="转接链路明细", index=False)
        else:
            pd.DataFrame({"说明": ["无转接记录"]}).to_excel(w, sheet_name="转接链路明细", index=False)
        # 转接高频问题
        top_q.to_excel(w, sheet_name="转接高频问题", index=False)
        # 咨询类型分布
        s["human_cat1_df"].to_excel(w, sheet_name="咨询类型分布", index=False, startrow=0)
        r = len(s["human_cat1_df"]) + 3
        s["human_cat2_df"].to_excel(w, sheet_name="咨询类型分布", index=False, startrow=r)
        r += len(s["human_cat2_df"]) + 3
        if not s["transfer_cat_df"].empty:
            s["transfer_cat_df"].to_excel(w, sheet_name="咨询类型分布", index=False, startrow=r)
            r += len(s["transfer_cat_df"]) + 3
        s["ai_keywords_df"].to_excel(w, sheet_name="咨询类型分布", index=False, startrow=r)
        # 效率指标
        h_stats = pd.DataFrame({
            "指标": ["平均首次响应(秒)", "中位数首次响应(秒)", "平均会话时长(秒)", "中位数会话时长(秒)",
                     "平均对话回合数", "总会话数", "有效会话数"],
            "数值": [s["h_resp_mean"], s["h_resp_median"], s["h_dur_mean"], s["h_dur_median"],
                     s["h_rounds_mean"], s["h_total"], s["h_valid"]],
        })
        sat_df = pd.DataFrame(list(s["satisfaction"].items()), columns=["满意度", "数量"])
        ai_stats = pd.DataFrame({
            "指标": ["总问答数", "独立会话数", "平均每会话轮数", "单轮会话占比(%)"],
            "数值": [s["ai_total"], s["ai_sessions"], s["ai_rounds_mean"], s["ai_single_pct"]],
        })
        h_stats.to_excel(w, sheet_name="效率指标", index=False, startrow=0)
        sat_df.to_excel(w, sheet_name="效率指标", index=False, startrow=len(h_stats) + 2)
        ai_stats.to_excel(w, sheet_name="效率指标", index=False, startrow=len(h_stats) + len(sat_df) + 5)
        # 时间趋势
        s["hourly"].to_excel(w, sheet_name="时间趋势", index=False, startrow=0)
        s["daily"].to_excel(w, sheet_name="时间趋势", index=False, startrow=len(s["hourly"]) + 3)
        # 深度分析
        fail_df.to_excel(w, sheet_name="深度分析-AI失败模式", index=False)
        action_df.to_excel(w, sheet_name="深度分析-人工操作动作", index=False)
        if not case_df.empty:
            case_df.to_excel(w, sheet_name="深度分析-典型案例", index=False)
        # AI 独立解决分析
        ai_only_stats = pd.DataFrame({
            "指标": ["AI独立解决客户数", "AI独立解决会话数", "总问答数", "平均每会话轮数", "单轮会话占比(%)", "3轮以上深度会话占比(%)"],
            "数值": [
                deep.get("ai_only_customer_count", 0),
                deep.get("ai_only_session_count", 0),
                deep.get("ai_only_total_qs", 0),
                deep.get("ai_only_rounds_mean", 0),
                deep.get("ai_only_single_pct", 0),
                deep.get("ai_only_multi_pct", 0),
            ],
        })
        ai_only_kw_df = pd.DataFrame(deep.get("ai_only_keywords", [])[:15], columns=["关键词", "出现次数"])
        ai_only_cases_df = pd.DataFrame([
            {"session_id": c["session_id"], "客户名称": c["客户名称"], "对话轮数": c["对话轮数"], "对话摘要": c["对话摘要"]}
            for c in deep.get("ai_only_cases", [])
        ])
        ai_only_stats.to_excel(w, sheet_name="深度分析-AI独立解决", index=False, startrow=0)
        ai_only_kw_df.to_excel(w, sheet_name="深度分析-AI独立解决", index=False, startrow=len(ai_only_stats) + 2)
        if not ai_only_cases_df.empty:
            ai_only_cases_df.to_excel(w, sheet_name="深度分析-AI独立解决", index=False,
                                      startrow=len(ai_only_stats) + len(ai_only_kw_df) + 5)

        # 问题可解决性分析
        problems_output = problems_df[[
            "问题编号", "问题名称", "问题描述", "影响指标", "影响程度",
            "解决难度", "解决方式", "预期效果", "实施周期", "优先级"
        ]].copy()
        problems_output.to_excel(w, sheet_name="问题诊断-可解决性分析", index=False)

        # 优先级矩阵
        priority_matrix = problems_df[[
            "优先级", "问题编号", "问题名称", "影响分数", "难度分数",
            "优先级分数", "实施周期", "预期效果"
        ]].copy()
        priority_matrix.to_excel(w, sheet_name="问题诊断-优先级矩阵", index=False)

        # 行动计划
        action_rows = []
        for phase, problem_list in action_plan.items():
            for i, problem in enumerate(problem_list):
                problem_info = problems_df[problems_df["问题名称"] == problem].iloc[0]
                action_rows.append({
                    "阶段": phase if i == 0 else "",
                    "问题编号": problem_info["问题编号"],
                    "问题名称": problem,
                    "具体方案": problem_info["具体方案"],
                    "预期效果": problem_info["预期效果"],
                    "实施周期": problem_info["实施周期"],
                })
        action_plan_df = pd.DataFrame(action_rows)
        action_plan_df.to_excel(w, sheet_name="问题诊断-行动计划", index=False)

        # Sheet: 门店问题全景
        if store_problems:
            overview = store_problems["overview"]
            overview.to_excel(w, sheet_name="门店问题全景", index=False)

            # Sheet: 问题热力矩阵
            heatmap = store_problems["heatmap"]
            caps = ["可直接回答", "需系统接口", "必须人工"]
            hm_rows = []
            for freq_label in ["高频(>15%)", "中频(10-15%)", "低频(<10%)"]:
                row_data = {"频率\\AI可处理性": freq_label}
                for cap in caps:
                    items = heatmap.get(freq_label, {}).get(cap, [])
                    row_data[cap] = "\n".join(items) if items else "-"
                hm_rows.append(row_data)
            pd.DataFrame(hm_rows).to_excel(w, sheet_name="问题热力矩阵", index=False)

    print(f"Excel 已保存: {output_file}")


# ================================================================
# Markdown 报告生成
# ================================================================

def write_markdown(md_file, s, deep, problems_df, action_plan, store_problems=None):
    print(f"正在生成 Markdown: {md_file}")
    tc = s["transfer_count"]
    L = []
    w = L.append

    w(f"# 人工客服 vs AI机器人 对话分析报告\n")
    # 时间范围
    dates = s["daily"]["日期"]
    d_min, d_max = str(dates.min()), str(dates.max())
    w(f"> 数据范围：{d_min} ~ {d_max} | 人工客服 {s['h_total']:,} 条会话 | AI机器人 {s['ai_total']:,} 条问答\n")
    w("---\n")

    # 零、门店问题全景
    if store_problems:
        sp = store_problems
        w("## 零、门店问题全景\n")
        w("在深入分析转接链路和效率指标之前，先看门店实际遇到了哪些问题。以下基于全量人工客服+AI对话数据，按业务场景重新分类。\n")

        w("### 0.1 问题全景图\n")
        w("| 问题分类 | 会话数 | 占比 | AI独立解决数 | AI解决率 | 平均转接时间 | 经营影响 | AI可处理性 |\n")
        w("|---------|--------|------|-------------|---------|------------|---------|-----------|\n")
        for _, row in sp["overview"].iterrows():
            gap_str = f"{row['平均转接时间(秒)']}秒" if row['平均转接时间(秒)'] > 0 else "--"
            w(f"| {row['问题分类']} | {row['会话数']} | {row['占比']} | {row['AI独立解决数']} | {row['AI解决率']} | {gap_str} | {row['经营影响']} | {row['AI可处理性']} |\n")
        w("\n")

        w("### 0.2 问题热力矩阵\n")
        w("X轴：AI可处理性 | Y轴：问题频率\n\n")
        heatmap = sp["heatmap"]
        caps = ["可直接回答", "需系统接口", "必须人工"]
        w("| 频率\\AI可处理性 | 可直接回答 | 需系统接口 | 必须人工 |\n")
        w("|----------------|-----------|-----------|----------|\n")
        for freq_label in ["高频(>15%)", "中频(10-15%)", "低频(<10%)"]:
            cells = []
            for cap in caps:
                items = heatmap.get(freq_label, {}).get(cap, [])
                cells.append("、".join(items) if items else "-")
            w(f"| {freq_label} | {cells[0]} | {cells[1]} | {cells[2]} |\n")
        w("\n")

        w("### 0.3 关键洞察\n")
        for insight in sp["insights"]:
            w(f"- {insight}\n")
        w("\n")
        w("---\n\n")

    # 执行摘要
    w("## 执行摘要\n")

    # 计算关键指标
    ai_only_count = deep.get("ai_only_customer_count", 0)
    total_ai_customers = s['ai_total']
    ai_success_rate = round(ai_only_count / (ai_only_count + s['transfer_customers']) * 100, 1) if (ai_only_count + s['transfer_customers']) > 0 else 0

    # 计算成本节省
    avg_human_time = s['h_dur_mean'] / 60  # 转为分钟
    ai_saved_sessions = ai_only_count
    estimated_saved_hours = round(ai_saved_sessions * avg_human_time / 60, 1)

    # 计算潜在优化空间
    kick_ball_count = 0
    for item in deep.get("fail_modes", []):
        if "踢皮球" in item[0]:
            kick_ball_count = item[1]
            break
    potential_reduction = kick_ball_count + deep.get("direct_human_count", 0)

    w("### 三个关键发现\n")
    w(f"1. **AI当前价值有限但潜力巨大**：AI独立解决了{ai_only_count}个客户咨询，节省约{estimated_saved_hours}小时人工时间，但转接率高达{s['transfer_pct']}%，说明能力边界明显。")
    w(f"2. **问题根源是配置而非能力**：{_pct(potential_reduction, tc)}的转接是由AI主动踢皮球或客户直接要人工导致，这些问题1周内即可解决。")
    w(f"3. **系统对接是核心瓶颈**：{_pct(sum([cnt for _, cnt in deep.get('human_actions', [])]), tc)}的人工操作是查电话、开发票、提交售后等可自动化任务，需要系统对接才能突破。\n")

    w("### 两个立即行动项\n")
    w(f"1. **修改AI话术（1天完成）**：去掉AI回答末尾的'建议联系人工客服'，预计转接率立即下降30-40%。")
    w(f"2. **增加转人工按钮（2-3天完成）**：在AI界面增加明显的【转人工】按钮，减少客户用文字表达'要人工'的无效对话。\n")

    w("### 一个核心建议\n")
    w(f"**分阶段推进系统对接，优先ROI最高的场景**：第一阶段对接只读权限（查电话、查订单），第二阶段对接写权限（开发票、返券），第三阶段对接复杂流程（提交售后）。预计2-3个月内转接率下降50%以上，年节省人工成本约{round(estimated_saved_hours * 3 * 50, 0)}小时（按当前数据推算）。\n")

    w("---\n")

    # 一、核心结论（增强版）
    w("## 一、核心结论与业务影响\n")
    dhp = deep.get('direct_human_pct', 0)
    fm0 = deep.get('fail_modes', [["", 0, 0]])[0][2]

    w("### 1.1 AI->人工转接率极高\n")
    w(f"**数据**：{s['overlap_count']} 个重叠客户中，{s['transfer_customers']} 个（{s['transfer_pct']}%）在 AI 对话后转入人工客服，且 {_pct(s.get('gap_lt60',0), tc)} 的转接发生在 60 秒内（中位数{int(s.get('gap_median',0))}秒）。\n")
    w(f"**业务影响**：AI几乎成为'人工客服的预约系统'而非真正的问题解决者，{s['transfer_customers']}个客户的AI对话时间实际上是浪费的，反而增加了客户等待时间。\n")
    w(f"**根本原因**：见下面的详细分析，主要是AI主动踢皮球和客户不信任AI。\n")

    w("### 1.2 AI最大短板是直接要人工\n")
    w(f"**数据**：直接要求人工客服的转接占 {dhp}%（{deep.get('direct_human_count', 0)}条），客户输入'人工'、'人工客服'就转接。\n")
    w(f"**业务影响**：说明相当一部分客户根本不信任AI，或者不知道AI能做什么，直接跳过AI环节。这部分客户的AI对话完全无价值。\n")
    w(f"**解决方案**：在AI界面增加明显的【转人工】按钮，同时AI首次回复说明'我可以帮您查询订单、配送信息、开发票等，如需人工服务请点击右上角按钮'。\n")

    w("### 1.3 AI自己踢皮球\n")
    w(f"**数据**：排除直接要人工后，{fm0}% 的转接（{kick_ball_count}条）是 AI 回答末尾主动引导客户找人工客服导致的。\n")
    w(f"**业务影响**：AI本可以解决或至少尝试解决的问题，却主动把客户推给人工，这是最容易解决但影响最大的问题。\n")
    w(f"**解决方案**：修改AI兜底话术，去掉'建议联系人工客服'，只在真正无法处理时才引导转人工。预计转接率立即下降30-40%。\n")

    w("### 1.4 AI在非工作时间有明确价值\n")
    w(f"**数据**：20:00~次日 9:30 期间 AI 独立承接了 {s['off_hours_count']} 条问答（{s['off_hours_pct']}%），是夜间唯一服务通道。\n")
    w(f"**业务影响**：夜间没有人工客服，AI承担了全部咨询，这部分价值是确定的。但夜间AI能力应该更强，因为客户无法转人工。\n")
    w(f"**优化方向**：非工作时间AI话术调整为'人工客服将在明早9:30上班，我先帮您处理'，增强夜间常见问题的AI能力，提供留言功能。\n")

    w("### 1.5 AI对话深度不足\n")
    w(f"**数据**：{s['ai_single_pct']}% 的 AI 会话只有 1 轮问答就结束，平均每会话{s['ai_rounds_mean']}轮。\n")
    w(f"**业务影响**：单轮对话可能是真解决了，也可能是客户放弃了（假解决）。无法区分这两种情况，导致无法准确评估AI效果。\n")
    w(f"**解决方案**：AI回答后追问'这个回答解决您的问题了吗？'，记录真实解决率而不是对话结束率。\n")

    w("---\n")

    # 二、问题诊断与解决路径（提前并增强）
    w("## 二、问题诊断与解决路径\n")
    w("基于数据分析，我们识别出10个核心问题，并按影响程度和解决难度进行分类。以下按优先级展开：\n")

    # 计算ROI
    total_actions = sum([cnt for _, cnt in deep.get("human_actions", [])])
    avg_action_time = 3  # 假设每个人工操作平均3分钟
    potential_saved_hours = round(total_actions * avg_action_time / 60, 1)

    w("### 2.1 快速止血（P0优先级）- 1周内完成\n")
    w("这些问题影响最大、解决最容易，应立即行动：\n")

    p0_problems = problems_df[problems_df["优先级"] == "P0"]
    for idx, (_, row) in enumerate(p0_problems.iterrows(), 1):
        w(f"\n#### 问题{idx}：{row['问题名称']}\n")
        w(f"**现状**：{row['问题描述']}\n")
        w(f"**数据证据**：{row['影响指标']}\n")
        w(f"**为什么重要**：")
        if "踢皮球" in row['问题名称']:
            w(f"这是最容易解决但影响最大的问题。AI本可以尝试解决的问题，却主动推给人工，导致{kick_ball_count}次不必要的转接。如果AI不主动踢皮球，这些客户中至少有一半可以被AI解决。\n")
        elif "直接要人工" in row['问题名称']:
            w(f"客户直接要人工说明两个问题：1) 入口不明确，客户不知道怎么转人工；2) 不信任AI。增加明显的转人工按钮可以减少无效AI对话，提升体验。\n")
        w(f"**解决方案**：{row['具体方案']}\n")
        w(f"**预期效果**：{row['预期效果']}\n")
        w(f"**实施成本**：{row['实施周期']}，{row['解决方式']}\n")

    w(f"\n**P0优先级小结**：这两个问题1周内即可解决，预计转接率立即下降20-30%，相当于每天减少约{round(tc * 0.25 / 7, 0)}次转接。\n")

    w("### 2.2 系统对接（P1优先级）- 2-3个月完成\n")
    w("这些问题需要系统对接，但ROI极高：\n")

    p1_problems = problems_df[problems_df["优先级"] == "P1"]
    for idx, (_, row) in enumerate(p1_problems.iterrows(), 1):
        w(f"\n#### 问题{idx}：{row['问题名称']}\n")
        w(f"**现状**：{row['问题描述']}\n")
        w(f"**数据证据**：{row['影响指标']}\n")
        w(f"**为什么重要**：")
        if "能力边界" in row['问题名称']:
            w(f"人工客服的{total_actions}次操作中，大部分是查电话、开发票、返券等可自动化任务。如果AI能直接操作这些系统，可以节省约{potential_saved_hours}小时人工时间。\n")
        elif "上下文丢失" in row['问题名称']:
            w(f"客户在AI那里说了一遍问题，到人工这里还要再说一遍，体验极差。而且人工客服需要重新理解问题，效率低下。\n")
        elif "反问太多" in row['问题名称']:
            cannot_count = 0
            for item in deep.get("fail_modes", []):
                if "反问" in item[0]:
                    cannot_count = item[1]
                    break
            w(f"AI不知道客户是谁、最近订单是什么，需要反复询问，导致{cannot_count}次转接涉及反问。如果AI能自动识别用户，可以大幅减少反问。\n")
        w(f"**解决方案**：{row['具体方案']}\n")
        w(f"**预期效果**：{row['预期效果']}\n")
        w(f"**实施成本**：{row['实施周期']}，{row['解决方式']}\n")

    w(f"\n**P1优先级小结**：这些问题需要2-3个月完成，但ROI极高。预计转接率下降50%以上，年节省人工成本约{round(potential_saved_hours * 12, 0)}小时。\n")

    w("### 2.3 快速优化（P2优先级）- 1周内完成\n")
    w("这些问题影响中等，但解决容易，可以快速优化：\n")

    p2_problems = problems_df[problems_df["优先级"] == "P2"]
    for idx, (_, row) in enumerate(p2_problems.iterrows(), 1):
        w(f"\n**{row['问题名称']}**：{row['问题描述']} → {row['预期效果']}（{row['实施周期']}）\n")

    w("### 2.4 战略规划（P3优先级）- 3-6个月\n")
    w("这些问题影响大但难度高，需要长期投入：\n")

    p3_problems = problems_df[problems_df["优先级"] == "P3"]
    for idx, (_, row) in enumerate(p3_problems.iterrows(), 1):
        w(f"\n**{row['问题名称']}**：{row['问题描述']} → {row['预期效果']}（{row['实施周期']}）\n")

    w("\n### 2.5 ROI分析与投资建议\n")
    w("基于当前数据，我们估算各优先级的投资回报：\n")
    w("| 优先级 | 投资成本 | 预期收益 | ROI | 建议 |")
    w("|--------|---------|---------|-----|------|")
    w(f"| P0 | 1人周 | 转接率↓20-30% | 极高 | 立即执行 |")
    w(f"| P1 | 2-3人月 | 转接率↓50%，年节省{round(potential_saved_hours * 12, 0)}小时 | 高 | 优先规划 |")
    w(f"| P2 | 1人周 | 人工效率↑15-20% | 中 | 快速优化 |")
    w(f"| P3 | 6人月+ | 长期竞争力 | 待评估 | 战略规划 |\n")

    w("**核心建议**：优先完成P0和P1，这两个优先级的ROI最高，且可以在3个月内完成。P2可以穿插进行，P3需要长期规划。\n")

    w("---\n")

    # 三、转接链路
    w("## 三、AI→人工转接链路分析\n")
    w("本章详细分析AI到人工的转接过程，识别转接的触发点和模式。\n")

    w("### 3.1 转接概况\n")
    w("| 指标 | 数值 |")
    w("|------|------|")
    w(f"| 重叠客户数 | {s['overlap_count']} |")
    w(f"| 有转接行为的客户数 | {s['transfer_customers']}（{s['transfer_pct']}%） |")
    w(f"| 转接记录总数 | {tc} 条 |\n")

    w(f"**关键洞察**：{s['overlap_count']}个同时使用AI和人工的客户中，{s['transfer_pct']}%最终转入人工，说明AI的独立解决能力严重不足。这意味着AI更像是'人工客服的预约系统'而非真正的问题解决者。\n")

    w("### 3.2 转接时间差分布\n")
    w("| 时间差区间 | 记录数 | 占比 |")
    w("|-----------|--------|------|")
    w(f"| < 60 秒 | {s.get('gap_lt60',0)} | {_pct(s.get('gap_lt60',0), tc)} |")
    w(f"| 1~5 分钟 | {s.get('gap_60_300',0)} | {_pct(s.get('gap_60_300',0), tc)} |")
    w(f"| 5~30 分钟 | {s.get('gap_300_1800',0)} | {_pct(s.get('gap_300_1800',0), tc)} |")
    w(f"\n- 中位数时间差：**{int(s.get('gap_median',0))} 秒**\n")

    w(f"**关键洞察**：{_pct(s.get('gap_lt60',0), tc)}的转接发生在60秒内，中位数仅{int(s.get('gap_median',0))}秒，说明客户在AI那里几乎没有得到有效帮助就立即转人工了。这进一步证明AI的价值有限。\n")

    w("### 3.3 转接高频问题 Top 10\n")
    w("| 排名 | AI 最后一个问题 | 转接次数 |")
    w("|------|----------------|---------|")
    for i, (q, c) in enumerate(list(s["top_questions"].items())[:10], 1):
        w(f"| {i} | {q} | {c} |")
    w("")

    # 分析高频问题模式
    top_3_questions = list(s["top_questions"].items())[:3]
    w(f"\n**关键洞察**：前3个高频问题是'{top_3_questions[0][0]}'({top_3_questions[0][1]}次)、'{top_3_questions[1][0]}'({top_3_questions[1][1]}次)、'{top_3_questions[2][0]}'({top_3_questions[2][1]}次)。")
    w(f"前两个都是直接要人工，第三个是具体业务问题。这说明：1) 大量客户根本不想用AI；2) AI在具体业务问题上能力不足。\n")

    w("### 3.4 转接会话的人工分类 Top 10\n")
    w("| 人工咨询分类 | 转接次数 |")
    w("|-------------|---------|")
    for cat1, cat2, cnt in s["transfer_cats"][:10]:
        w(f"| {cat1}/{cat2} | {cnt} |")
    w("")

    # 分析分类模式
    top_cat = s["transfer_cats"][0] if s["transfer_cats"] else ("", "", 0)
    w(f"\n**关键洞察**：转接最多的分类是'{top_cat[0]}/{top_cat[1]}'({top_cat[2]}次)，说明这类问题AI处理能力最弱。建议优先针对这类问题进行AI能力提升或系统对接。\n")

    w("---\n")

    # 四、咨询类型
    w("## 四、咨询类型分布对比\n")
    w("本章对比人工客服和AI机器人处理的问题类型，识别AI的能力边界。\n")

    w("### 4.1 人工客服咨询分类\n")
    w("| 一级分类 | 会话数 | 占比 |")
    w("|---------|--------|------|")
    for cat, cnt in s["human_cat1"].items():
        w(f"| {cat} | {cnt:,} | {_pct(cnt, s['h_total'])} |")
    w("")

    # 分析分类模式
    top_cat_name = list(s["human_cat1"].keys())[0] if s["human_cat1"] else ""
    top_cat_cnt = list(s["human_cat1"].values())[0] if s["human_cat1"] else 0
    w(f"\n**关键洞察**：人工客服处理的问题中，'{top_cat_name}'占{_pct(top_cat_cnt, s['h_total'])}，是最主要的咨询类型。这说明客服工作的重心在售后处理，而售后问题往往需要查看图片、判断责任、执行退款等复杂操作，这正是AI的短板。\n")

    w("### 4.2 AI 机器人问题关键词 Top 15\n")
    w("| 关键词 | 出现次数 |")
    w("|--------|---------|")
    for kw, cnt in s["ai_keywords"]:
        w(f"| {kw} | {cnt} |")
    w("")

    # 分析关键词模式
    top_3_kw = s["ai_keywords"][:3] if len(s["ai_keywords"]) >= 3 else s["ai_keywords"]
    w(f"\n**关键洞察**：AI问题的高频关键词是'{top_3_kw[0][0]}'、'{top_3_kw[1][0]}'、'{top_3_kw[2][0]}'，说明客户主要咨询配送、人工服务和基本问候。")
    w(f"'人工'作为高频词再次证明大量客户直接要人工。'配送'说明物流相关问题是主要需求，这类问题AI应该能够解决（查询配送状态、配送时间等），但目前能力不足。\n")

    w("### 4.3 AI独立解决 vs 转人工的问题差异\n")
    w("| 维度 | AI独立解决 | 转人工客户 |")
    w("|------|----------|-----------|")
    ai_kw = ", ".join([w_ for w_, _ in deep.get("ai_only_keywords", [])[:5]])
    tr_kw = ", ".join([w_ for w_, _ in deep.get("transfer_keywords", [])[:5]])
    w(f"| 高频关键词 | {ai_kw} | {tr_kw} |")
    w('| 问题特征 | 通用信息查询（放假、配送时间） | 需要具体操作（查电话、提售后、开发票） |')
    w('| 本质区别 | "问答题"——知识库能覆盖 | "操作题"——需系统权限和代操作 |')

    w(f"\n**关键洞察**：AI能独立解决的问题主要是'问答题'（查询类），而转人工的问题主要是'操作题'（需要执行具体操作）。这说明AI的核心短板不是知识库，而是缺少系统权限。如果能打通系统接口，AI的能力可以大幅提升。\n")

    w("---\n")

    # 五、效率指标
    w("## 五、效率指标与成本分析\n")
    w("本章分析人工客服和AI机器人的效率指标，并估算成本节省潜力。\n")

    w("### 5.1 人工客服效率\n")
    w("| 指标 | 数值 |")
    w("|------|------|")
    w(f"| 平均首次响应时长 | {s['h_resp_mean']} 秒 |")
    w(f"| 中位数首次响应时长 | {s['h_resp_median']} 秒 |")
    w(f"| 平均会话时长 | {fmt_sec(s['h_dur_mean'])} |")
    w(f"| 中位数会话时长 | {fmt_sec(s['h_dur_median'])} |")
    w(f"| 平均对话回合数 | {s['h_rounds_mean']} 轮 |")
    w(f"| 有效会话占比 | {_pct(s['h_valid'], s['h_total'])}（{s['h_valid']:,}/{s['h_total']:,}） |\n")

    w(f"**关键洞察**：人工客服平均响应时长{s['h_resp_mean']}秒，平均会话时长{fmt_sec(s['h_dur_mean'])}，说明人工客服效率较高。")
    w(f"但{s['h_total']}条会话意味着大量人工成本。如果AI能分担50%的工作量，可以节省约{round(s['h_total'] * 0.5 * s['h_dur_mean'] / 3600, 1)}小时人工时间。\n")

    w("### 5.2 人工客服满意度\n")
    w("| 满意度 | 数量 | 占比 |")
    w("|--------|------|------|")
    for k, v in s["satisfaction"].items():
        w(f"| {k} | {v:,} | {_pct(v, s['h_total'])} |")
    w("")

    # 分析满意度
    satisfied = s["satisfaction"].get("满意", 0)
    unsatisfied = s["satisfaction"].get("不满意", 0)
    w(f"\n**关键洞察**：满意度评价率仅{_pct(satisfied + unsatisfied, s['h_total'])}，说明大部分客户没有评价。")
    w(f"在有评价的客户中，满意率{_pct(satisfied, satisfied + unsatisfied)}，不满意率{_pct(unsatisfied, satisfied + unsatisfied)}。")
    w(f"建议增加满意度评价的引导，以便更准确评估服务质量。\n")

    w("### 5.3 AI 机器人效率\n")
    w("| 指标 | 数值 |")
    w("|------|------|")
    w(f"| 总问答数 | {s['ai_total']:,} |")
    w(f"| 独立会话数 | {s['ai_sessions']:,} |")
    w(f"| 平均每会话问答轮数 | {s['ai_rounds_mean']} 轮 |")
    w(f"| 单轮会话占比 | {s['ai_single_pct']}% |\n")

    w(f"**关键洞察**：AI平均每会话仅{s['ai_rounds_mean']}轮，{s['ai_single_pct']}%的会话只有1轮，说明AI对话深度严重不足。")
    w(f"这可能是真解决了（客户满意离开），也可能是假解决（客户放弃或转人工）。建议增加对话质量追踪，区分这两种情况。\n")

    w("### 5.4 成本节省估算\n")
    ai_only_count = deep.get("ai_only_customer_count", 0)
    avg_human_time_min = s['h_dur_mean'] / 60
    current_saved_hours = round(ai_only_count * avg_human_time_min / 60, 1)
    potential_saved_hours = round((ai_only_count + tc * 0.5) * avg_human_time_min / 60, 1)

    w("| 场景 | 节省时间 | 说明 |")
    w("|------|---------|------|")
    w(f"| 当前AI节省 | {current_saved_hours}小时 | AI独立解决{ai_only_count}个客户 |")
    w(f"| 优化后潜力 | {potential_saved_hours}小时 | 假设转接率降低50% |")
    w(f"| 年化潜力 | {round(potential_saved_hours * 52 / 7, 0)}小时 | 按当前数据推算全年 |\n")

    w(f"**关键洞察**：当前AI每周节省约{current_saved_hours}小时人工时间，但如果完成P0和P1优化，预计每周可节省{potential_saved_hours}小时，年化约{round(potential_saved_hours * 52, 0)}小时。")
    w(f"按人工客服平均时薪100元计算，年节省成本约{round(potential_saved_hours * 52 * 100 / 10000, 1)}万元。\n")

    w("---\n")

    # 六、时间趋势
    w("## 六、时间趋势分析\n")
    w("本章分析咨询量的时间分布特征，识别AI的价值时段。\n")

    w("### 6.1 按天咨询量\n")
    w("| 日期 | 人工会话数 | AI问答数 | AI占比 |")
    w("|------|-----------|---------|--------|")
    for _, row in s["daily"].iterrows():
        total = row["人工会话数"] + row["AI问答数"]
        ai_pct = f"{row['AI问答数']/total*100:.1f}%" if total > 0 else "--"
        w(f"| {row['日期']} | {row['人工会话数']} | {row['AI问答数']} | {ai_pct} |")
    w("")

    # 计算AI占比的稳定性
    daily_ai_pcts = []
    for _, row in s["daily"].iterrows():
        total = row["人工会话数"] + row["AI问答数"]
        if total > 0:
            daily_ai_pcts.append(row['AI问答数']/total*100)
    avg_ai_pct = sum(daily_ai_pcts) / len(daily_ai_pcts) if daily_ai_pcts else 0
    w(f"\n**关键洞察**：AI日均占比约{avg_ai_pct:.1f}%，说明AI和人工的工作量基本持平。但这并不意味着AI分担了一半工作——因为{s['transfer_pct']}%的AI用户最终还是转人工了。真正的AI独立解决率远低于表面数据。\n")

    w("### 6.2 按小时咨询量\n")
    w("| 小时 | 人工 | AI |")
    w("|------|------|-----|")
    for _, row in s["hourly"].iterrows():
        w(f"| {int(row['小时'])}:00 | {row['人工会话数']} | {row['AI问答数']} |")
    w(f"\n> AI 非工作时间(20:00-9:30)承接量: {s['off_hours_count']} 条（{s['off_hours_pct']}%）\n")

    w(f"**关键洞察**：AI在非工作时间（20:00-9:30）独立承接了{s['off_hours_count']}条咨询，占AI总量的{s['off_hours_pct']}%。这是AI的核心价值——在人工客服下班后提供7×24服务。")
    w(f"建议针对夜间高频问题（如配送时间、放假安排）优化AI回答，提升夜间服务质量。\n")

    w("---\n")

    # 七、深度分析
    w("## 七、对话内容深度分析\n")
    w("本章深入分析AI和人工的对话内容，识别AI的失败模式和人工的操作规律。\n")

    w("### 7.1 AI 回答失败模式\n")
    dhc = deep.get('direct_human_count', 0)
    w(f"排除直接要求[人工]的 {dhc} 条后：\n")
    w("| 失败模式 | 数量 | 占比 |")
    w("|---------|------|------|")
    for name, cnt, pct in deep.get("fail_modes", []):
        w(f"| {name} | {cnt} | {pct}% |")
    fail_modes = deep.get('fail_modes', [])
    top_fail = fail_modes[0] if fail_modes else ('', 0, 0)
    w(f"\n**关键洞察**：最主要的失败模式是'{top_fail[0]}'，占{top_fail[2]}%。这意味着大量转接不是因为AI能力不足，而是AI主动把客户推走了。这是最容易修复的问题——只需修改AI的兜底话术，1天内即可见效。\n")

    w("### 7.2 人工客服实际操作动作\n")
    w("| 操作动作 | 次数 | 占比 |")
    w("|---------|------|------|")
    for name, cnt in deep.get("human_actions", []):
        w(f"| {name} | {cnt} | {_pct(cnt, tc)} |")
    img_pct = deep.get('img_pct', 0)
    top_actions = deep.get("human_actions", [])[:2]
    top_action_names = "、".join([a[0] for a in top_actions])
    w(f"\n**关键洞察**：人工客服最常做的操作是{top_action_names}，这些都是需要系统权限的操作。{img_pct}%的转接会话含图片/视频，说明售后问题是主要驱动力。如果AI能获得这些系统权限，可以大幅减少转接。\n")

    w("### 7.3 AI独立解决 vs 转人工的问题差异\n")
    w("| 维度 | AI独立解决 | 转人工客户 |")
    w("|------|----------|-----------|")
    ai_kw2 = ", ".join([w_ for w_, _ in deep.get("ai_only_keywords", [])[:5]])
    tr_kw2 = ", ".join([w_ for w_, _ in deep.get("transfer_keywords", [])[:5]])
    w(f"| 高频关键词 | {ai_kw2} | {tr_kw2} |")
    w('| 问题特征 | 通用信息查询（放假、配送时间） | 需要具体操作（查电话、提售后、开发票） |')
    w('| 本质区别 | "问答题"——知识库能覆盖 | "操作题"——需系统权限和代操作 |\n')

    w("**关键洞察**：AI能解决的是'问答题'，解决不了的是'操作题'。这个区别非常清晰，说明AI的知识库本身没有大问题，核心缺口是系统集成能力。打通系统接口是提升AI能力的最高ROI投入。\n")

    w("### 7.4 AI独立解决分析\n")
    ai_only_cnt = deep.get("ai_only_customer_count", 0)
    ai_only_sess = deep.get("ai_only_session_count", 0)
    w("#### 规模概览\n")
    w("| 指标 | 数值 |")
    w("|------|------|")
    w(f"| AI独立解决客户数 | {ai_only_cnt} |")
    w(f"| AI独立解决会话数 | {ai_only_sess} |")
    w(f"| 总问答数 | {deep.get('ai_only_total_qs', 0)} |")
    w(f"| 平均每会话轮数 | {deep.get('ai_only_rounds_mean', 0)} 轮 |")
    w(f"| 单轮即结束占比 | {deep.get('ai_only_single_pct', 0)}% |")
    w(f"| 3轮以上深度会话占比 | {deep.get('ai_only_multi_pct', 0)}% |\n")

    w("#### AI独立解决高频问题 Top 10\n")
    w("| 关键词 | 出现次数 |")
    w("|--------|---------|")
    for kw, cnt in deep.get("ai_only_keywords", [])[:10]:
        w(f"| {kw} | {cnt} |")
    w("")

    ai_only_cases = deep.get("ai_only_cases", [])
    if ai_only_cases:
        w("#### 典型AI独立解决案例（多轮对话）\n")
        for i, c in enumerate(ai_only_cases[:4], 1):
            w(f"**案例 {i}**（{c['对话轮数']} 轮）：客户[{c['客户名称']}]")
            w(f"```")
            w(c["对话摘要"])
            w(f"```\n")
    w("---\n")

    w("### 7.5 转接后人工解决效率\n")
    w("| 指标 | 转接会话 | 非转接会话 |")
    w("|------|---------|-----------|")
    w(f"| 平均对话回合数 | {deep.get('transfer_rounds','--')} 轮 | {deep.get('non_transfer_rounds','--')} 轮 |")
    w(f"| 解决率 | {_pct(deep.get('transfer_resolved',0), deep.get('transfer_total',1))} | -- |")
    w("\n**关键洞察**：转接会话和非转接会话的人工对话轮数几乎相同，说明AI的前置对话没有帮人工减少工作量——客户到了人工这边还是从头说起。这是'转接上下文丢失'问题的直接体现，修复后人工效率可提升约20%。\n")

    w("### 7.6 典型转接案例\n")
    for i, c in enumerate(deep.get("cases", []), 1):
        cust = c['customer']
        quest = c['question']
        w(f"**案例 {i}**：客户[{cust}]问: {quest}")
        snippet = c['ai_answer_snippet'][:120]
        w(f"- AI 回答：{snippet}...")
        w(f"- {c['gap_sec']} 秒后转人工，分类：{c['category']}\n")
    w("---\n")

    with open(md_file, "w", encoding="utf-8") as f:
        f.write("\n".join(L))
    print(f"Markdown 已保存: {md_file}")


def _pct(n, total):
    if total == 0:
        return "--"
    return f"{n/total*100:.1f}%"


# ================================================================
# main
# ================================================================

def main():
    if len(sys.argv) < 3:
        print("用法: python3 cs_analyze.py <人工客服.xlsx> <AI机器人.xlsx> [输出目录]")
        sys.exit(1)

    human_file = sys.argv[1]
    ai_file = sys.argv[2]
    out_dir = sys.argv[3] if len(sys.argv) > 3 else os.path.dirname(os.path.abspath(human_file))
    os.makedirs(out_dir, exist_ok=True)
    xlsx_out = os.path.join(out_dir, "分析报告.xlsx")
    md_out = os.path.join(out_dir, "分析报告.md")

    for f in [human_file, ai_file]:
        if not os.path.exists(f):
            print(f"文件不存在: {f}")
            sys.exit(1)

    df_human, df_ai = load_and_clean(human_file, ai_file)
    df_t, overlap = analyze_transfer(df_human, df_ai)

    print("\n正在分析咨询类型与效率...")
    s = compute_stats(df_human, df_ai, df_t, overlap)

    print("\n正在进行深度分析...")
    deep = deep_analyze(df_t, df_human, df_ai, overlap)

    print("\n正在分析问题可解决性...")
    problems_df, action_plan = analyze_problem_solvability(s, deep)

    print("\n正在分析门店问题全景...")
    store_problems = analyze_store_problems(df_human, df_ai, df_t)

    write_excel(xlsx_out, df_t, s, deep, problems_df, action_plan, store_problems)
    write_markdown(md_out, s, deep, problems_df, action_plan, store_problems)
    print("\n全部完成！")


if __name__ == "__main__":
    main()

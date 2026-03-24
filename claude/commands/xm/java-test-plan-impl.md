---
allowed-tools: Bash(java:*), Bash(mvn:*), Bash(git:*), Bash(grep:*), Bash(find:*), Bash(ls:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Task(code-task-executor), Skill(mvn-tester), Skill(memory:memory-search)
description: 根据自测方案文档，自动生成 JUnit5 集成测试代码
argument-hint: "测试方案文档路径（可选，默认搜索 docs/**/test-plan.md）"
---

## Context

- 工作目录：!`pwd`
- 当前分支：!`git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "(空仓库)"`
- 输入参数（方案文档路径或 TC 编号范围）：$ARGUMENTS

## 工作目标

读取测试方案文档（test-plan.md），生成可编译运行的 JUnit5 集成测试代码。

**最终交付物**：`src/test/java/.../XxxServiceTest.java` — 可直接运行的集成测试类

---

## 工作流程

0. **回顾项目 Memory**：使用 `memory:memory-search` 搜索已有测试代码规范和模式

1. **收集输入**：通过 AskUserQuestion 确认：
   - 测试方案文档位置（默认搜索 `docs/**/test-plan.md`）
   - 需要实现的用例范围（全部 / 指定 TC 编号）

2. **分析项目测试基础设施**（Explore Subagent）：
   - 扫描现有测试文件，提取测试基类、`@SpringBootTest` 启动类、tenantId/warehouseNo 常量
   - 确认 DO 类字段列表，读取 Mapper XML 中 INSERT SQL 包含的列
   - 读取 Repository 接口，确认可用的 update 方法

3. **设计测试任务分组**：
   - 按被测类分组（每个 XxxServiceTest 为一组）
   - 判断分组间正交性（不同 Service/DAO → 正交，可并行）
   - 制定任务列表，每组包含需要实现的 TC 编号列表

4. **并行生成测试代码**：为每个正交分组启动一个 `code-task-executor` subagent 并行执行

   **Subagent 调用格式**：
   ```
   subagent_type: "code-task-executor"
   prompt: |
     ## 任务：生成 {XxxServiceTest} 测试类
     ## 工作目录：{pwd 输出的绝对路径}

     ### 项目规范（必须遵守）
     - 测试框架：JUnit5 + @SpringBootTest + @Transactional + @Rollback
     - 每个测试方法独立造数，不依赖执行顺序
     - 断言必须精确，禁止用 assertNotNull 代替具体值断言
     - 造数只设置 INSERT SQL 中存在的字段

     ### 测试基础设施信息
     {tenantId, warehouseNo, 测试基类, 启动类 等}

     ### 要实现的用例
     {从 test-plan.md 粘贴对应的 TC 内容}

     ### 只能创建/修改以下文件
     {测试文件绝对路径}
   ```

5. **汇总结果**：
   - 收集所有 subagent 执行结果，汇总改动文件和执行状态
   - 如有失败，分析是否影响其他分组，决定是否人工介入

6. **运行测试验证**：调用 `mvn-tester` 运行生成的测试类，确认全部通过

---

## 测试代码规范

### 测试类结构

```java
@SpringBootTest(classes = WmsApplication.class)
@Slf4j
@Transactional
@Rollback
public class XxxServiceTest {

    private static final Long TENANT_ID = ?L;
    private static final Integer WAREHOUSE_NO = ?;

    @Resource
    private XxxService xxxService;

    @Resource
    private XxxDAO xxxDAO;

    @BeforeAll  // 必须是 static
    public static void beforeAll() {
        UserBase userBase = new UserBase();
        userBase.setTenantId(TENANT_ID);
        userBase.setBizUserId(0);
        userBase.setNickname("test");
        AdminUtil.USER_BASE.set(userBase);
    }
}
```

### 造数辅助方法规范

```java
// 只设置 INSERT SQL 中存在的字段
private XxxDO buildXxxDO(...) { ... }

// INSERT 不含的字段（如 current_quantity）通过 Repository 单独 update
private void updateMetrics(String code, Long quantity) {
    Xxx entity = repository.findOne(...);
    if (entity != null) repository.updateXxx(entity.getId(), quantity);
}

// 标准数据集：插入 + 更新指标
private void insertStandardTestData() {
    xxxDAO.creates(List.of(buildXxxDO(...)));
    updateMetrics("code1", 50L);
}
```

### 测试方法规范

```java
// 命名：test{方法名}_{场景描述}
@Test
public void testGetXxx_normalQuery() {
    insertStandardTestData();                                   // 独立造数
    XxxReqDTO req = new XxxReqDTO();
    req.setField(value);
    XxxResDTO res = xxxService.getXxx(req);
    log.info("result: {}", JSON.toJSONString(res));             // 方便调试
    Assertions.assertEquals(expectedValue, res.getField());    // 精确断言
}

// 异常测试
@Test
public void testCreateXxx_invalidParam_throwsBizException() {
    BizException ex = Assertions.assertThrows(BizException.class,
            () -> xxxService.createXxx(cmd));
    Assertions.assertEquals("精确的异常消息", ex.getMessage());
}
```

## 关键检查清单

### 编译前
- [ ] DO 类每个 setter 对应实际存在的字段
- [ ] INSERT SQL 不含的字段不在 buildXxxDO 中设置
- [ ] import 列表完整（Assertions, JSON, PageInfo 等）
- [ ] `@BeforeAll` 方法是 static 的
- [ ] 大括号数量匹配

### 数据一致性
- [ ] TENANT_ID / WAREHOUSE_NO 从现有测试中提取，与测试环境一致
- [ ] 造数前缀独特，避免与现有数据冲突
- [ ] 每个测试方法独立造数，不依赖执行顺序

### 断言完整性
- [ ] 写接口：返回值 + 数据库查询双验证
- [ ] 读接口：验证每个 DTO 字段
- [ ] 异常接口：assertThrows + getMessage 精确匹配
- [ ] 分页接口：total + list.size() + pages
- [ ] 导出接口：验证返回 true/false

## 注意事项

1. 文件过大时分块写入（先 Write 前 50 行，再 Edit 追加）
2. 测试类放在与现有测试相同的包路径下
3. 不要 mock 内部 Repository/DAO，走真实数据库
4. 外部 Facade（Dubbo）在集成测试中通常走真实调用（测试环境），除非明确要求 mock

#!/usr/bin/env node

/**
 * Java类注释生成Skill
 * 自动为Java类生成标准的Javadoc注释
 */

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

class JavaClassCommentGenerator {
    constructor() {
        this.author = this.getGitUsername();
        this.currentDate = this.getCurrentDate();
        this.version = '1.0';
    }

    /**
     * 获取git配置的用户名
     */
    getGitUsername() {
        try {
            const username = execSync('git config user.name', { encoding: 'utf8' }).trim();
            return this.processAuthorName(username);
        } catch (error) {
            console.warn('无法获取git用户名，使用默认值 "author"');
            return 'author';
        }
    }

    /**
     * 处理作者名称
     * @param {string} name - 原始名称
     */
    processAuthorName(name) {
        // 转换为小写
        let processed = name.toLowerCase();

        // 中文转换为拼音（简化处理）
        // 这里使用简单的拼音映射，实际项目中建议使用专门的拼音库
        const pinyinMap = {
            '张': 'zhang',
            '李': 'li',
            '王': 'wang',
            '刘': 'liu',
            '陈': 'chen',
            '杨': 'yang',
            '赵': 'zhao',
            '黄': 'huang',
            '周': 'zhou',
            '吴': 'wu'
        };

        // 如果名称过长（超过10个字符），使用首字母缩写
        if (processed.length > 10) {
            // 简化处理：取每个字符的首字母或拼音首字母
            let abbreviations = [];
            for (let char of name) {
                if (pinyinMap[char]) {
                    abbreviations.push(pinyinMap[char][0]);
                } else {
                    abbreviations.push(char.toLowerCase());
                }
            }
            processed = abbreviations.join('');
        }

        return processed;
    }

    /**
     * 获取当前日期时间
     */
    getCurrentDate() {
        const now = new Date();
        const year = now.getFullYear();
        const month = String(now.getMonth() + 1).padStart(2, '0');
        const day = String(now.getDate()).padStart(2, '0');
        const hours = String(now.getHours()).padStart(2, '0');
        const minutes = String(now.getMinutes()).padStart(2, '0');

        return `${year}/${month}/${day} ${hours}:${minutes}`;
    }

    /**
     * 生成Javadoc注释
     * @param {string} classDescription - 类的功能描述
     */
    generateJavadocComment(classDescription) {
        return `/**
 * [智能生成的类功能描述]
 * @author [git用户名]
 * @date [当前时间 YYYY/MM/DD HH:mm]
 * @version 1.0
 */`;
    }

    /**
     * 查找Java文件
     * @param {string} dir - 搜索目录
     */
    findJavaFiles(dir) {
        const javaFiles = [];

        function walkDirectory(currentDir) {
            const files = fs.readdirSync(currentDir);

            for (const file of files) {
                const filePath = path.join(currentDir, file);
                const stat = fs.statSync(filePath);

                if (stat.isDirectory()) {
                    // 跳过node_modules、target等目录
                    if (!['node_modules', 'target', '.git', 'build'].includes(file)) {
                        walkDirectory(filePath);
                    }
                } else if (file.endsWith('.java')) {
                    javaFiles.push(filePath);
                }
            }
        }

        walkDirectory(dir);
        return javaFiles;
    }

    /**
     * 检查Java类是否需要添加注释
     * @param {string} filePath - Java文件路径
     */
    needsComment(filePath) {
        const content = fs.readFileSync(filePath, 'utf8');

        // 检查是否已经有类级别的Javadoc注释
        const classMatch = content.match(/public\s+class\s+(\w+)/);
        if (!classMatch) {
            return false; // 没有找到类定义
        }

        const className = classMatch[1];
        const classIndex = content.indexOf(classMatch[0]);

        // 查找类定义之前的注释
        const beforeClass = content.substring(0, classIndex);

        // 检查是否已经有完整的Javadoc注释
        const hasJavadoc = /\/\*\*[\s\S]*?\*\//.test(beforeClass);

        return !hasJavadoc;
    }

    /**
     * 为Java文件添加类注释
     * @param {string} filePath - Java文件路径
     * @param {string} classDescription - 类的功能描述
     */
    addClassComment(filePath, classDescription) {
        const content = fs.readFileSync(filePath, 'utf8');

        // 查找类定义
        const classMatch = content.match(/(\s*)(public\s+class\s+(\w+))/);
        if (!classMatch) {
            console.error(`在文件 ${filePath} 中未找到类定义`);
            return false;
        }

        const indent = classMatch[1];
        const classDefinition = classMatch[2];

        // 生成Javadoc注释
        const javadocComment = this.generateJavadocComment(classDescription);

        // 构建新的文件内容
        const newComment = `${indent}${javadocComment}\n${indent}${classDefinition}`;
        const newContent = content.replace(classMatch[0], newComment);

        // 写入文件
        fs.writeFileSync(filePath, newContent, 'utf8');

        return true;
    }

    /**
     * 智能生成类描述
     * @param {string} className - 类名
     */
    generateClassDescription(className) {
        // 基于类名模式智能生成功能描述
        const patterns = [
            { regex: /Service$/, desc: '$0服务' },
            { regex: /Controller$/, desc: '$0控制器' },
            { regex: /Repository$/, desc: '$0数据访问层' },
            { regex: /Dao$/, desc: '$0数据访问对象' },
            { regex: /Entity$/, desc: '$0实体类' },
            { regex: /Model$/, desc: '$0模型类' },
            { regex: /Dto$/, desc: '$0数据传输对象' },
            { regex: /Vo$/, desc: '$0视图对象' },
            { regex: /Config$/, desc: '$0配置类' },
            { regex: /Util$/, desc: '$0工具类' },
            { regex: /Helper$/, desc: '$0辅助类' },
            { regex: /Manager$/, desc: '$0管理器' },
            { regex: /Handler$/, desc: '$0处理器' },
            { regex: /Processor$/, desc: '$0处理器' },
            { regex: /Exception$/, desc: '$0异常类' },
            { regex: /Test$/, desc: '$0测试类' },
            { regex: /Interceptor$/, desc: '$0拦截器' },
            { regex: /Filter$/, desc: '$0过滤器' },
            { regex: /Listener$/, desc: '$0监听器' },
            { regex: /Adapter$/, desc: '$0适配器' }
        ];

        // 尝试匹配已知模式
        for (const pattern of patterns) {
            if (pattern.regex.test(className)) {
                return pattern.desc.replace('$0', className);
            }
        }

        // 默认描述
        return `${className}类`;
    }

    /**
     * 交互式获取类描述（保留原有方法以兼容手动模式）
     * @param {string} className - 类名
     */
    async getClassDescription(className) {
        // 在自动模式下使用智能生成
        return this.generateClassDescription(className);
    }

    /**
     * 自动为单个Java文件添加注释
     * @param {string} filePath - Java文件路径
     */
    async autoAddComment(filePath) {
        try {
            // 检查文件是否存在
            if (!fs.existsSync(filePath)) {
                return false;
            }

            // 检查是否需要添加注释
            if (!this.needsComment(filePath)) {
                return false; // 已有注释或不需要注释
            }

            const content = fs.readFileSync(filePath, 'utf8');
            const classMatch = content.match(/public\s+class\s+(\w+)/);

            if (!classMatch) {
                return false; // 没有找到public class
            }

            const className = classMatch[1];
            const classDescription = this.generateClassDescription(className);

            console.log(`📄 自动处理新建文件: ${filePath}`);
            console.log(`  类名: ${className}`);
            console.log(`  描述: ${classDescription}`);

            const success = this.addClassComment(filePath, classDescription);

            if (success) {
                console.log(`✅ 已为 ${className} 自动生成类注释`);
                return true;
            }
        } catch (error) {
            console.error(`❌ 自动处理文件 ${filePath} 时出错:`, error.message);
        }

        return false;
    }

    /**
     * 主要执行逻辑
     */
    async run() {
        console.log('🔍 搜索Java文件...');

        const currentDir = process.cwd();
        const javaFiles = this.findJavaFiles(currentDir);

        if (javaFiles.length === 0) {
            console.log('❌ 未找到Java文件');
            return;
        }

        console.log(`✅ 找到 ${javaFiles.length} 个Java文件`);

        const filesNeedingComment = javaFiles.filter(file => this.needsComment(file));

        if (filesNeedingComment.length === 0) {
            console.log('✅ 所有Java文件都已有类注释');
            return;
        }

        console.log(`📝 发现 ${filesNeedingComment.length} 个文件需要添加类注释:`);
        filesNeedingComment.forEach(file => console.log(`  - ${file}`));

        // 为每个文件添加注释
        for (const filePath of filesNeedingComment) {
            try {
                const content = fs.readFileSync(filePath, 'utf8');
                const classMatch = content.match(/public\s+class\s+(\w+)/);

                if (classMatch) {
                    const className = classMatch[1];
                    const classDescription = await this.getClassDescription(className);

                    console.log(`📄 处理文件: ${filePath}`);
                    console.log(`  类名: ${className}`);
                    console.log(`  描述: ${classDescription}`);

                    const success = this.addClassComment(filePath, classDescription);

                    if (success) {
                        console.log(`✅ 已为 ${className} 添加类注释`);
                    } else {
                        console.log(`❌ 为 ${className} 添加类注释失败`);
                    }
                }
            } catch (error) {
                console.error(`❌ 处理文件 ${filePath} 时出错:`, error.message);
            }
        }

        console.log('\n🎉 Java类注释生成完成！');
        console.log(`📊 处理统计:`);
        console.log(`  - 总Java文件数: ${javaFiles.length}`);
        console.log(`  - 需要添加注释: ${filesNeedingComment.length}`);
        console.log(`  - 作者: ${this.author}`);
        console.log(`  - 生成时间: ${this.currentDate}`);
    }
}

/**
 * 自动处理单个Java文件（用于Claude自动触发）
 * @param {string} filePath - Java文件路径
 */
async function autoProcessJavaFile(filePath) {
    const generator = new JavaClassCommentGenerator();
    return await generator.autoAddComment(filePath);
}

// 如果直接运行此脚本
if (require.main === module) {
    const generator = new JavaClassCommentGenerator();
    generator.run().catch(console.error);
}

module.exports = JavaClassCommentGenerator;
module.exports.autoProcessJavaFile = autoProcessJavaFile;
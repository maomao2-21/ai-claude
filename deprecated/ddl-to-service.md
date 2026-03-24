---
allowed-tools: Bash(java:*), Bash(find:*), Bash(grep:*), Bash(sed:*), Bash(cut:*), Bash(head:*), Bash(ls:*), Bash(cat:*), Bash(echo:*), Bash(awk:*), Bash(mktemp:*), Bash(rm:*), Read(*), Write(*), Edit(*), MultiEdit(*), Glob(*), Search(*)
description: 快速根据DDL建表语句自动生成Spring Boot服务代码，包括Entity、Repository、Service、Controller等全栈组件
argument-hint: "完整的DDL建表语句"
---

## Context
- 应用的当前路径（工作目录，basename为应用名）: !`pwd`
- Spring Boot Application类名字: !`find ./ -name "*Application.java" -type f | head -5`
- Spring Boot Application类包路径: !`find ./ -name "*Application.java" -type f | head -1 | xargs grep "package" | cut -d' ' -f2 | tr -d ';'`

## 核心指令

您的唯一目的是根据以下‘基于ProductSearchSynonymDictionary模块的完整实现`，根据用户提供的新DDL生成完整的Spring Boot CRUD服务代码，包括Entity、Repository、Service、Controller等所有必要组件。所有的操作都必须基于实际的DDL内容和项目结构。
用户提供的DDL为：
```sql
$ARGUMENTS
```

请你一步步构建出符合DDD架构的企业级REST API。

## 1. 数据库设计（DDL）

### 1.1 表结构设计

以ProductSearchSynonymDictionary为例，这是ES搜索同义词字典表：

```sql
CREATE TABLE `product_search_synonym_dictionary` (
  `id` INTEGER AUTO_INCREMENT COMMENT '自增主键，唯一标识每条同义词记录',
  `synonym_terms` VARCHAR(255) COMMENT '同义词条目，存储同义词组或同义词映射关系，用于扩展搜索范围',
  `created_by` VARCHAR(255) COMMENT '记录创建人，用于追踪谁添加了此同义词条目',
  `updated_by` VARCHAR(255) COMMENT '记录最后更新人，用于追踪谁最后修改了此同义词条目',
  `created_at` TIMESTAMP COMMENT '记录创建时间，用于追踪同义词条目的添加时间',
  `updated_at` TIMESTAMP COMMENT '记录最后更新时间，用于追踪同义词条目的最后修改时间',
  PRIMARY KEY (`id`)
) COMMENT 'ES用到的同义词表，每一行是一组同义词';
```

### 1.2 设计原则

1. **主键设计**：使用自增整数作为主键，简单高效
2. **审计字段**：包含创建人、更新人、创建时间、更新时间
3. **业务字段**：根据实际业务需求设计核心字段
4. **注释规范**：每个字段都要有清晰的中文注释

## 2. DDD架构设计

### 2.1 分层架构概览

```
┌─────────────────────────────────────────────────┐
│                   接口层                        │
│        (Controller + Input/VO)                  │
├─────────────────────────────────────────────────┤
│                   应用层                        │
│         (Application Service)                   │
├─────────────────────────────────────────────────┤
│                   领域层                        │
│      (Entity + Domain Service + Repository)     │
├─────────────────────────────────────────────────┤
│                 基础设施层                      │
│        (Mapper + DO + Repository Impl)          │
├─────────────────────────────────────────────────┤
│                 数据库层                        │
│              (MySQL Table)                      │
└─────────────────────────────────────────────────┘
```

### 2.2 各层职责说明

- **接口层**：处理HTTP请求，参数验证，响应格式化
- **应用层**：业务流程编排，事务管理，异常处理
- **领域层**：核心业务逻辑，业务规则验证，仓储接口定义
- **基础设施层**：数据访问实现，外部服务集成，技术细节

## 3. 详细实现步骤

### 3.1 领域层实现

#### 3.1.1 实体类设计

```java
// ProductSearchSynonymDictionaryEntity.java
@Data
public class ProductSearchSynonymDictionaryEntity {
    private Long id;
    private String synonymTerms;
    private String createdBy;
    private String updatedBy;
    private Date createdAt;
    private Date updatedAt;
}
```

**设计要点**：
- 使用包装类型（Long而非long）避免NPE
- 字段命名使用驼峰命名法
- 使用@Data注解自动生成getter/setter

#### 3.1.2 参数对象设计

```java
// 查询参数
@Data
public class ProductSearchSynonymDictionaryQueryParam extends BasePageInput {
    private Long id;
    private String synonymTerms;
    private String createdBy;
    private String updatedBy;
    private Date createdAt;
    private Date updatedAt;
}

// 命令参数
@Data
public class ProductSearchSynonymDictionaryCommandParam {
    private Long id;
    private String synonymTerms;
    private String createdBy;
    private String updatedBy;
}
```

**设计要点**：
- 查询参数继承BasePageInput支持分页
- 命令参数只包含必要的业务字段
- 区分查询和命令参数，职责单一

#### 3.1.3 仓储接口设计

```java
// 查询仓储接口
public interface ProductSearchSynonymDictionaryQueryRepository {
    PageInfo<ProductSearchSynonymDictionaryEntity> getPage(ProductSearchSynonymDictionaryQueryParam param);
    ProductSearchSynonymDictionaryEntity selectById(Long id);
    List<ProductSearchSynonymDictionaryEntity> selectByCondition(ProductSearchSynonymDictionaryQueryParam param);
}

// 命令仓储接口
public interface ProductSearchSynonymDictionaryCommandRepository {
    ProductSearchSynonymDictionaryEntity insertSelective(ProductSearchSynonymDictionaryEntity entity);
    int updateSelectiveById(ProductSearchSynonymDictionaryEntity entity);
    int remove(Long id);
}
```

**设计要点**：
- 接口命名体现职责（Query/Command）
- 方法命名清晰表达意图
- 返回类型符合使用场景

#### 3.1.4 领域服务设计

```java
@Service
public class ProductSearchSynonymDictionaryCommandDomainService {

    @Autowired
    private ProductSearchSynonymDictionaryCommandRepository commandRepository;

    public ProductSearchSynonymDictionaryEntity insert(ProductSearchSynonymDictionaryCommandParam param) {
        // 业务逻辑验证
        if (StringUtils.isBlank(param.getSynonymTerms())) {
            throw new BizException("同义词内容不能为空");
        }

        // 构建实体
        ProductSearchSynonymDictionaryEntity entity = new ProductSearchSynonymDictionaryEntity();
        entity.setSynonymTerms(param.getSynonymTerms());
        entity.setCreatedBy(param.getCreatedBy());
        entity.setUpdatedBy(param.getUpdatedBy());
        entity.setCreatedAt(new Date());
        entity.setUpdatedAt(new Date());

        return commandRepository.insertSelective(entity);
    }

    // 其他方法...
}
```

**设计要点**：
- 包含核心业务逻辑
- 参数验证和业务规则检查
- 事务控制在应用层处理

### 3.2 基础设施层实现

#### 3.2.1 数据对象设计

```java
// ProductSearchSynonymDictionary.java (DO)
@Data
public class ProductSearchSynonymDictionary {
    private Integer id;
    private String synonymTerms;
    private String createdBy;
    private String updatedBy;
    private Date createdAt;
    private Date updatedAt;
}
```

**设计要点**：
- DO对象与数据库表结构一一对应
- 字段类型与JDBC类型匹配
- 独立于领域实体，避免领域层依赖基础设施

#### 3.2.2 Mapper接口设计

```java
// ProductSearchSynonymDictionaryMapper.java
@Repository
public interface ProductSearchSynonymDictionaryMapper {

    List<ProductSearchSynonymDictionaryEntity> getPage(ProductSearchSynonymDictionaryQueryParam param);

    ProductSearchSynonymDictionary selectById(Long id);

    List<ProductSearchSynonymDictionary> selectByCondition(ProductSearchSynonymDictionaryQueryParam param);

    int insertSelective(ProductSearchSynonymDictionary record);

    int updateSelectiveById(ProductSearchSynonymDictionary record);

    int remove(Long id);
}
```

#### 3.2.3 MyBatis XML映射

```xml
<!-- ProductSearchSynonymDictionaryMapper.xml -->
<mapper namespace="net.summerfarm.manage.infrastructure.mapper.searchSynonym.ProductSearchSynonymDictionaryMapper">

    <!-- 结果集映射 -->
    <resultMap id="productSearchSynonymDictionaryResultMap" type="net.summerfarm.manage.infrastructure.model.searchSynonym.ProductSearchSynonymDictionary">
        <id column="id" property="id" jdbcType="INTEGER"/>
        <result column="synonym_terms" property="synonymTerms" jdbcType="VARCHAR"/>
        <result column="created_by" property="createdBy" jdbcType="VARCHAR"/>
        <result column="updated_by" property="updatedBy" jdbcType="VARCHAR"/>
        <result column="created_at" property="createdAt" jdbcType="TIMESTAMP"/>
        <result column="updated_at" property="updatedAt" jdbcType="TIMESTAMP"/>
    </resultMap>

    <!-- 动态查询条件 -->
    <sql id="whereColumnBySelect">
        <trim prefix="WHERE" prefixOverrides="AND | OR">
            <if test="id != null">
                AND t.id = #{id}
            </if>
            <if test="synonymTerms != null and synonymTerms !=''">
                AND t.synonym_terms like CONCAT('%',#{synonymTerms},'%')
            </if>
        </trim>
    </sql>

    <!-- 分页查询 -->
    <select id="getPage" parameterType="net.summerfarm.manage.domain.searchSynonym.param.query.ProductSearchSynonymDictionaryQueryParam" resultType="net.summerfarm.manage.domain.searchSynonym.entity.ProductSearchSynonymDictionaryEntity">
        SELECT
            t.id id,
            t.synonym_terms synonymTerms,
            t.created_by createdBy,
            t.updated_by updatedBy,
            t.created_at createdAt,
            t.updated_at updatedAt
        FROM product_search_synonym_dictionary t
        <include refid="whereColumnBySelect" />
        ORDER BY t.id DESC
    </select>

</mapper>
```

**设计要点**：
- 使用ResultMap映射数据库字段到Java对象
- 动态SQL支持灵活查询条件
- 分页查询使用PageHelper插件
- SQL片段复用提高维护性

#### 3.2.4 转换器设计

```java
// ProductSearchSynonymDictionaryConverter.java
public class ProductSearchSynonymDictionaryConverter {

    public static ProductSearchSynonymDictionaryEntity toProductSearchSynonymDictionaryEntity(ProductSearchSynonymDictionary source) {
        if (source == null) {
            return null;
        }

        ProductSearchSynonymDictionaryEntity target = new ProductSearchSynonymDictionaryEntity();
        target.setId(source.getId().longValue());
        target.setSynonymTerms(source.getSynonymTerms());
        target.setCreatedBy(source.getCreatedBy());
        target.setUpdatedBy(source.getUpdatedBy());
        target.setCreatedAt(source.getCreatedAt());
        target.setUpdatedAt(source.getUpdatedAt());

        return target;
    }

    public static List<ProductSearchSynonymDictionaryEntity> toProductSearchSynonymDictionaryEntityList(List<ProductSearchSynonymDictionary> sourceList) {
        if (CollectionUtils.isEmpty(sourceList)) {
            return new ArrayList<>();
        }

        return sourceList.stream()
                .map(ProductSearchSynonymDictionaryConverter::toProductSearchSynonymDictionaryEntity)
                .collect(Collectors.toList());
    }
}
```

**设计要点**：
- 处理DO和Entity之间的转换
- 处理数据类型转换（Integer到Long）
- 空值检查和集合处理
- 使用Stream API提高代码质量

#### 3.2.5 仓储实现设计

```java
// ProductSearchSynonymDictionaryQueryRepositoryImpl.java
@Repository
public class ProductSearchSynonymDictionaryQueryRepositoryImpl implements ProductSearchSynonymDictionaryQueryRepository {

    @Autowired
    private ProductSearchSynonymDictionaryMapper productSearchSynonymDictionaryMapper;

    @Override
    public PageInfo<ProductSearchSynonymDictionaryEntity> getPage(ProductSearchSynonymDictionaryQueryParam param) {
        Integer pageSize = param.getPageSize();
        Integer pageIndex = param.getPageIndex();
        PageHelper.startPage(pageIndex, pageSize);
        List<ProductSearchSynonymDictionaryEntity> entities = productSearchSynonymDictionaryMapper.getPage(param);
        return PageInfo.of(entities);
    }

    @Override
    public ProductSearchSynonymDictionaryEntity selectById(Long id) {
        return ProductSearchSynonymDictionaryConverter.toProductSearchSynonymDictionaryEntity(
                productSearchSynonymDictionaryMapper.selectById(id));
    }
}
```

**设计要点**：
- 实现Repository接口
- 集成PageHelper处理分页
- 使用Converter进行对象转换
- 委托Mapper进行数据库操作

### 3.3 应用层实现

#### 3.3.1 服务接口设计

```java
// 查询服务接口
public interface ProductSearchSynonymDictionaryQueryService {
    PageInfo<ProductSearchSynonymDictionaryEntity> getPage(ProductSearchSynonymDictionaryQueryInput input);
    ProductSearchSynonymDictionaryEntity getDetail(Long id);
}

// 命令服务接口
public interface ProductSearchSynonymDictionaryCommandService {
    ProductSearchSynonymDictionaryEntity insert(ProductSearchSynonymDictionaryCommandInput input);
    int update(ProductSearchSynonymDictionaryCommandInput input);
    int delete(Integer id);
}
```

#### 3.3.2 服务实现设计

```java
// 查询服务实现
@Service
public class ProductSearchSynonymDictionaryQueryServiceImpl implements ProductSearchSynonymDictionaryQueryService {

    @Autowired
    private ProductSearchSynonymDictionaryQueryRepository queryRepository;

    @Override
    public PageInfo<ProductSearchSynonymDictionaryEntity> getPage(ProductSearchSynonymDictionaryQueryInput input) {
        ProductSearchSynonymDictionaryQueryParam queryParam = ProductSearchSynonymDictionaryAssembler.toProductSearchSynonymDictionaryQueryParam(input);
        return queryRepository.getPage(queryParam);
    }

    @Override
    public ProductSearchSynonymDictionaryEntity getDetail(Long id) {
        if (Objects.isNull(id)) {
            throw new BizException("请求参数为空！");
        }
        return queryRepository.selectById(id);
    }
}

// 命令服务实现
@Service
@Transactional(rollbackFor = Exception.class)
public class ProductSearchSynonymDictionaryCommandServiceImpl implements ProductSearchSynonymDictionaryCommandService {

    @Autowired
    private ProductSearchSynonymDictionaryCommandDomainService commandDomainService;

    @Override
    public ProductSearchSynonymDictionaryEntity insert(ProductSearchSynonymDictionaryCommandInput input) {
        ProductSearchSynonymDictionaryCommandParam param = ProductSearchSynonymDictionaryAssembler.buildCreateParam(input);
        return commandDomainService.insert(param);
    }

    @Override
    public int update(ProductSearchSynonymDictionaryCommandInput input) {
        ProductSearchSynonymDictionaryCommandParam param = ProductSearchSynonymDictionaryAssembler.buildUpdateParam(input);
        return commandDomainService.update(param);
    }

    @Override
    public int delete(Integer id) {
        return commandDomainService.delete(id);
    }
}
```

**设计要点**：
- 使用@Transactional确保事务一致性
- 参数验证和异常处理
- 委托领域服务处理业务逻辑
- 使用Assembler转换参数对象

### 3.4 接口层实现

#### 3.4.1 输入输出模型设计

```java
// 查询输入模型
@Data
public class ProductSearchSynonymDictionaryQueryInput extends BasePageInput {
    private Long id;
    private String synonymTerms;
}

// 命令输入模型
@Data
public class ProductSearchSynonymDictionaryCommandInput {
    private Long id;
    private String synonymTerms;
    private String createdBy;
    private String updatedBy;
}

// 视图对象
@Data
public class ProductSearchSynonymDictionaryVO {
    private Long id;
    private String synonymTerms;
    private String createdBy;
    private String updatedBy;
    private Date createdAt;
    private Date updatedAt;
}
```

#### 3.4.2 组装器设计

```java
// ProductSearchSynonymDictionaryAssembler.java
public class ProductSearchSynonymDictionaryAssembler {

    public static ProductSearchSynonymDictionaryQueryParam toProductSearchSynonymDictionaryQueryParam(
            ProductSearchSynonymDictionaryQueryInput input) {
        if (input == null) {
            return null;
        }

        ProductSearchSynonymDictionaryQueryParam param = new ProductSearchSynonymDictionaryQueryParam();
        param.setId(input.getId());
        param.setSynonymTerms(input.getSynonymTerms());
        // 剩余字段的转换和组装

        return param;
    }

    public static ProductSearchSynonymDictionaryCommandParam buildCreateParam(
            ProductSearchSynonymDictionaryCommandInput input) {
        ProductSearchSynonymDictionaryCommandParam param = new ProductSearchSynonymDictionaryCommandParam();
        param.setSynonymTerms(input.getSynonymTerms());
        // 剩余字段的转换和组装

        return param;
    }

    public static ProductSearchSynonymDictionaryVO toProductSearchSynonymDictionaryVO(
            ProductSearchSynonymDictionaryEntity entity) {
        if (entity == null) {
            return null;
        }

        ProductSearchSynonymDictionaryVO vo = new ProductSearchSynonymDictionaryVO();
        vo.setId(entity.getId());
        vo.setSynonymTerms(entity.getSynonymTerms());
        // 剩余字段的转换和组装

        return vo;
    }
}
```

**设计要点**：
- 处理不同层次对象间的转换
- 空值检查确保安全性
- 命名清晰表达转换意图
- 支持多种转换场景

#### 3.4.3 控制器设计

```java
@RestController
@RequestMapping(value = "/synonyms")
public class ProductSearchSynonymDictionaryController {

    @Autowired
    private ProductSearchSynonymDictionaryCommandService commandService;

    @Autowired
    private ProductSearchSynonymDictionaryQueryService queryService;

    /**
     * 分页查询
     */
    @PostMapping(value = "/query/page")
    public CommonResult<PageInfo<ProductSearchSynonymDictionaryVO>> getPage(
            @RequestBody ProductSearchSynonymDictionaryQueryInput input) {
        PageInfo<ProductSearchSynonymDictionaryEntity> page = queryService.getPage(input);
        return CommonResult.ok(PageInfoConverter.toPageResp(page, ProductSearchSynonymDictionaryAssembler::toProductSearchSynonymDictionaryVO));
    }

    /**
     * 详情查询
     */
    @PostMapping(value = "/query/detail")
    public CommonResult<ProductSearchSynonymDictionaryVO> detail(
            @RequestBody ProductSearchSynonymDictionaryQueryInput input) {
        if (input == null || input.getId() == null) {
            throw new ParamsException("请求参数缺失:缺少id字段");
        }
        return CommonResult.ok(ProductSearchSynonymDictionaryAssembler.toProductSearchSynonymDictionaryVO(queryService.getDetail(input.getId())));
    }

    /**
     * 新增
     */
    @PostMapping(value = "/upsert/insert")
    public CommonResult<ProductSearchSynonymDictionaryVO> insert(
            @RequestBody ProductSearchSynonymDictionaryCommandInput input) {
        String userName = UserInfoHolder.getAdminName();
        input.setCreatedBy(userName);
        input.setUpdatedBy(userName);
        return CommonResult.ok(ProductSearchSynonymDictionaryAssembler.toProductSearchSynonymDictionaryVO(commandService.insert(input)));
    }

    /**
     * 修改
     */
    @PostMapping(value = "/upsert/update")
    public CommonResult<Integer> update(@RequestBody ProductSearchSynonymDictionaryCommandInput input) {
        String userName = UserInfoHolder.getAdminName();
        input.setUpdatedBy(userName);
        return CommonResult.ok(commandService.update(input));
    }

    /**
     * 删除
     */
    @PostMapping(value = "/upsert/delete")
    public CommonResult<Integer> delete(@RequestBody ProductSearchSynonymDictionaryCommandInput input) {
        if (input == null || input.getId() == null) {
            throw new ParamsException("请求参数缺失:缺少id字段");
        }
        String userName = UserInfoHolder.getAdminName();
        input.setUpdatedBy(userName);
        return CommonResult.ok(commandService.delete(input.getId()));
    }
}
```

**设计要点**：
- RESTful API设计风格
- 统一返回格式CommonResult
- 参数验证和异常处理
- 用户信息自动注入
- 支持文件下载功能

## 4. JUnit5单元测试实现

### 4.1 测试类设计

```java
@SpringBootTest(classes = Application.class)
@Slf4j
public class ProductSearchSynonymDictionaryCommandServiceTest {

    @Resource
    private ProductSearchSynonymDictionaryCommandService commandService;

    @Resource
    private ProductSearchSynonymDictionaryQueryService queryService;

    @Test
    public void testQuery() {
        ProductSearchSynonymDictionaryQueryInput input = new ProductSearchSynonymDictionaryQueryInput();
        input.setSynonymTerms("芒果");
        input.setPageSize(10);
        input.setPageIndex(1);

        PageInfo<ProductSearchSynonymDictionaryEntity> result = queryService.getPage(input);

        log.info("Query result: {}", result);
        Assertions.assertTrue(null != result);
        Assertions.assertTrue(result.getList().size() > 0);
    }

    @Test
    public void testInsert() {
        ProductSearchSynonymDictionaryCommandInput input = new ProductSearchSynonymDictionaryCommandInput();
        input.setSynonymTerms("芒果,台农,小台农,大青芒,青芒");

        ProductSearchSynonymDictionaryEntity entity = commandService.insert(input);

        log.info("Inserted entity: {}", entity);
        Assertions.assertNotNull(entity);
        Assertions.assertNotNull(entity.getId());
    }
}
```

**设计要点**：
- 使用Spring Boot Test注解
- 集成测试环境
- 测试查询和插入功能
- 使用断言验证结果
- 日志记录便于调试

## 5. 开发规范和最佳实践

### 5.1 命名规范

- **表名**：使用下划线分隔的小写字母（如：`product_search_synonym_dictionary`）
- **类名**：使用PascalCase（如：`ProductSearchSynonymDictionaryController`）
- **方法名**：使用camelCase，动词开头（如：`getPage`, `insert`）
- **变量名**：使用camelCase，有意义的名词（如：`synonymTerms`）
- **常量名**：使用UPPER_SNAKE_CASE（如：`MAX_PAGE_SIZE`）

### 5.2 包结构规范

```
net.summerfarm.manage/
├── domain/                          # 领域层
│   └── searchSynonym/
│       ├── entity/                  # 实体类
│       ├── repository/              # 仓储接口
│       ├── param/                   # 参数对象
│       │   ├── query/              # 查询参数
│       │   └── command/            # 命令参数
│       └── service/                 # 领域服务
├── application/                      # 应用层
│   ├── service/                     # 应用服务
│   │   └── searchSynonym/
│   │       ├── impl/               # 服务实现
│   │       ├── ProductSearchSynonymDictionaryQueryService.java
│   │       └── ProductSearchSynonymDictionaryCommandService.java
│   └── inbound/                     # 接口层
│       └── controller/
│           └── searchSynonym/
│               ├── input/           # 输入模型
│               │   ├── query/
│               │   └── command/
│               ├── vo/              # 视图对象
│               └── assembler/       # 组装器
└── infrastructure/                   # 基础设施层
    ├── mapper/                      # MyBatis映射器
    │   └── searchSynonym/
    ├── model/                       # 数据对象
    │   └── searchSynonym/
    ├── converter/                   # 转换器
    │   └── searchSynonym/
    └── repository/                  # 仓储实现
        └── searchSynonym/
```

### 5.3 代码质量要求

1. **单一职责**：每个类只负责一个功能
2. **开放封闭**：对扩展开放，对修改关闭
3. **依赖倒置**：依赖抽象而非具体实现
4. **接口隔离**：使用小而专一的接口
5. **异常处理**：统一的异常处理机制
6. **事务管理**：在应用层管理事务
7. **日志记录**：关键操作记录日志

### 5.4 性能优化建议

1. **数据库索引**：为查询字段创建合适索引
2. **分页查询**：避免全表扫描
3. **缓存策略**：合理使用Redis缓存
4. **批量操作**：减少数据库访问次数
5. **异步处理**：耗时操作使用异步模式

## 6. 文件生成模板

基于以上分析，可以总结出以下文件生成模板：

### 6.1 实体类模板

```java
@Data
public class {EntityName}Entity {
    private Long id;
    // 业务字段...
    private String createdBy;
    private String updatedBy;
    private Date createdAt;
    private Date updatedAt;
}
```

### 6.2 控制器模板

```java
@RestController
@RequestMapping(value = "/{apiPath}")
public class {EntityName}Controller {

    @Autowired
    private {EntityName}CommandService commandService;

    @Autowired
    private {EntityName}QueryService queryService;

    @PostMapping(value = "/query/page")
    public CommonResult<PageInfo<{EntityName}VO>> getPage(@RequestBody {EntityName}QueryInput input) {
        // 实现逻辑...
    }

    @PostMapping(value = "/upsert/insert")
    public CommonResult<{EntityName}VO> insert(@RequestBody {EntityName}CommandInput input) {
        // 实现逻辑...
    }

    // 其他方法...
}
```

### 6.3 测试类模板

```java
@SpringBootTest(classes = Application.class)
@Slf4j
public class {EntityName}ServiceTest {

    @Resource
    private {EntityName}CommandService commandService;

    @Resource
    private {EntityName}QueryService queryService;

    @Test
    public void testQuery() {
        // 测试查询逻辑...
    }

    @Test
    public void testInsert() {
        // 测试插入逻辑...
    }
}
```

## 7. 总结

通过ProductSearchSynonymDictionary模块的完整分析，我们总结出了从DDL到REST API的标准开发流程：

1. **数据库设计**：遵循三范式，添加审计字段
2. **DDD分层**：严格按领域驱动设计组织代码
3. **接口隔离**：区分查询接口和命令接口
4. **对象转换**：使用Assembler和Converter处理对象转换
5. **事务管理**：在应用层统一管理事务
6. **异常处理**：统一的异常处理和返回格式
7. **单元测试**：确保代码质量和功能正确性

这个模式可以复制到任何业务模块的开发中，无论是简单的CRUD操作还是复杂的业务逻辑，都可以遵循这个架构模式。对于AI助手来说，理解这个模式可以帮助快速生成符合企业级标准的代码。

**核心价值**：
- **可维护性**：清晰的分层结构便于维护和扩展
- **可测试性**：每层都可以独立测试
- **可复用性**：标准化的模式可以快速复制
- **一致性**：统一的代码风格和架构模式
- **质量保证**：完善的测试覆盖和异常处理
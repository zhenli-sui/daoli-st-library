# R172 战报 · OSCAT 内部 DUT 移植

**日期**：2026-12-09 ｜ **轮次**：R172-OSCATDUT ｜ **触发**：创始人指令「那就一直这个他们内部的 DUT 吧」

---

## 一、结论

R171 撤下的 33 件 OSCAT 隔离件，**救回 20 件**（60.6%）。核心是补齐了此前完全缺失的
**OSCAT 类型层**——R171 之所以全撤，正是因为库内一个 OSCAT 类型都没有。

| 项 | R171 结束时 | R172 结束时 |
|---|---|---|
| registry | 6,749 | **6,887**（+138） |
| 独立语义 | 6,141 | **6,270**（+129） |
| OSCAT 隔离件 | 33 件全撤 | **20 件入库 / 13 件留隔离** |
| 子库数 | 8 | **9**（新增 `DL_Types`） |
| 死链 | 0 | **0** |

---

## 二、关键发现：类型定义根本不在 POU 仓里

R171 的失败归因是「引用 `oscat_STRING250` 等内部类型，库内无符号」。本轮追查发现更根本的事实：

1. **`eclipse-oscat/oscat-libs-archive` 的 807 个 `.st` 里，一个 `TYPE` 定义都没有**——它只有 POU。
2. 类型定义在**同仓的历史发布包**里：`OSCAT_BASIC_LIB/ARCHIVE/rel336/oscat_basic_336.lib`
   与 `OSCAT_NETWORK_LIB/Archive/net135/codesys_network_135.lib`。
3. `.lib` 是 **CODESYS 旧二进制格式**（魔数 `CoDeSys+`，非 ZIP），但 **TYPE 块以明文存储**，
   可直接提取。
4. `.lib` 里的类型是**旧版**（`STRING(30)`、无前缀），而 archive 的 POU 用**新版 `oscat_` 前缀别名**。
   两者是不同代的 OSCAT——这是 R171 导入失败的深层原因。

**处理**：下载完整仓（312 MB），从 `.lib` 提取 14 个权威 STRUCT + 网络库 38 个类型，
再按命名规则还原 `oscat_` 前缀别名（经调用点实测校验）。

---

## 三、三处编译器方言差异（实测确认，非推测）

| 现象 | 编译器行为 | 处理 |
|---|---|---|
| 多维下标 `M[i][j]` | E045「Expected 2 dimensions, found 1」，只接受 `M[i, j]` | 5 件 162 处语法归一（索引值与赋值内容零改动） |
| 别名指向结构体 `TYPE X : SOME_STRUCT;` | 字段解析失败（E048 报字段名） | 14 个别名**展开为完整 STRUCT** |
| 指针下标 `PT[i]`（`oscat_pt_ARRAY`） | E059「Only variables of Array types are allowed」 | **无解**，3 件留隔离 |

---

## 四、平台层函数：上游根本不提供

`GET_CHAR` / `SHL_WORD` / `SHR_DWORD` / `SHL_DWORD` / `ROR_DWORD` / `ROL_DWORD` / `LIMIT_INT`
在 archive（807 POU）与全部 `.lib`/`.pro` 中**出现 0 次定义**——它们属 OSCAT 平台适配层，
随各 PLC 运行时库提供。库内要闭包编译，必须自研。

**`GET_CHAR` 实现经过三轮修正**（此处走了弯路，如实记录）：
1. 初版用 `STRING_TO_INT(MID(...))` —— **语义错**，`STRING_TO_INT('A')` 得不到 ASCII 码。
2. 改用 `MID(STR, POS, 1)` —— **参数顺序错**，IEC 签名是 `MID(IN, L, P)`（L 长度、P 起始）。
3. 终版用「可打印 ASCII 查表」：`CHR_TO_STRING` 逐段构造 chr(32)..chr(126)，
   `FIND` 定位后 `31 + 位置`。
   - `FIND` 的基准经上游用法反证为 **1-based**（`CHARNAME.st` 用 `LEFT(s, pos-1)` 取前缀）。
   - **数值验证**：95 个可打印 ASCII 全部正确，`chr(31)`/`chr(127)`/越界返回 0。

---

## 五、依赖件：12 件入库，9 件因方言问题隔离

为闭包联编，从 archive 导入 12 个内部函数（`ARRAY_VAR` / `TO_UPPER` / `BIT_OF_DWORD` /
`MD5_AUX` / `MODR` / `MULTIME` / `SIGN_R` / `FLOOR2` / `_DWORD_TO_REAL` 等），按规范改名。

另有 9 件**导入后仍编不过**，已隔离到 `_quarantine/r172_dep_uncompilable`：
- `DINT_TO_STRING(x,'%d')` —— 格式参数，RuSTy 不支持（E032）
- `VOID_GREATER` —— 泛型比较函数缺失（E073）
- `REAL_TO_DW(X:=...)` —— 调用参数形式不兼容（E089）

> **纪律**：这 9 件曾被误接入复闸常驻集，导致全批 33 件连坐 FAIL。发现后立即撤出，
> 复闸恢复 20 件 PASS。**不可编译的件绝不入常驻支撑集**。

---

## 六、质量核验（全项通过）

| 核验项 | 结果 |
|---|---|
| 逐件编译 | 138/138 PASS |
| 死链 | **0** |
| 独立语义 | 6,141 → **6,270**（净增 129） |
| 换序复测 | **3/3 PASS**（防顺序依赖） |
| 负向对照 | **3/3 真实出码**（E048 / E006+E007 / E052） |
| 撞名 | **0** |
| OSCAT 署名 | **116/116**（许可 §1.2 强制） |
| T 标记 | 全 **T2**；T3 运行测试**未执行**，未伪造 |

---

## 七、剩余 13 件留隔离（附明确归因）

| 件 | 阻塞原因 | 性质 |
|---|---|---|
| `ARRAYSDV` / `ARRAYSHUFFLE` / `BUFFERINSERTNW` | `oscat_pt_ARRAY` 指针下标 | **编译器硬障碍** |
| `BUFFERTOSTRINGNW` / `CSVPARSERBUF` / `CSVPARSERFILE` / `CTRLPWM` / `DLOGBOOL` / `DLOGREAL` / `IRTRANSSND4` / `ISIP4` | 依赖已隔离的 9 件不可编译依赖 | 需先解决方言 |
| `GENSIN` | 依赖 `MODR`/`MULTIME`/`SIGN_R`（已入库但原名桥接未覆盖小写调用） | 可续做 |
| `PackFPackMLStateNamefn` | `E_PackMLState` 枚举缺失 | 库内已有 26 件 PackML 规范件，无需补 |

---

## 八、账目与欠账

- **入库 138 件**：DUT 81 ｜ 平台函数 7 ｜ 原名桥接 15 ｜ 上游依赖 15 ｜ 救回隔离件 20
- **欠账**：
  - T3 运行测试 138 件待执行
  - 13 件 OSCAT 隔离件待方言适配
  - 9 件依赖件隔离中
  - 未登记历史件与历史重名仍待分诊

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MbusVifFieldFrameEncode
 * 类型 (Type)           : FC（通信：M-Bus DIF/VIF 数据字段编码）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·仪表总线
 * 功能 (Function)       : 主站下发或网关组包时要按 EN 13757-3 生成数据记录：
 *                         DIF 编码数据类型（8/16/32 位、BCD/整型）与功能字段，
 *                         VIF 编码物理量（体积 m³、能量 Wh、功率 W…）与 10^n 倍率。
 *                         本函数把"数据类型 + 物理量代码 + 倍率"三要素压成
 *                         DIF/VIF 两个字节，避免手工查表写错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 13757-3 DIF/VIF 编码表
 *                         结构独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 倍率超出 -3..3 返回 FALSE（超出标准 VIF 单向编码范围）。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nDataType : INT ｜ 0=8位 1=16位 2=24位 3=32位 4=BCD8 5=BCD16
// [IN ] nVifCode  : INT ｜ 物理量基码（0 体积 / 1 能量 / 2 功率 / 3 流量 / 4 温度）
// [IN ] nExp10    : INT ｜ 10 的幂次（-3..3）
// [OUT] nDif      : INT ｜ DIF 字节
// [OUT] nVif      : INT ｜ VIF 字节
// 调用示例 / usage: bOk := FC_DL_MbusVifFieldFrameEncode(3, 1, -1, nDif, nVif);
// 扫描周期 / scan:   组包时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；整数位运算跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MbusVifFieldFrameEncode : BOOL
VAR_INPUT
    nDataType : INT;
    nVifCode  : INT;
    nExp10    : INT;
END_VAR
VAR_OUTPUT
    nDif : INT;
    nVif : INT;
END_VAR
VAR
    nDifBase : INT;
    nVifBase : INT;
    nExpCode : INT;
END_VAR

nDif := 0;
nVif := 0;

IF (nDataType < 0) OR (nDataType > 5) THEN
    FC_DL_MbusVifFieldFrameEncode := FALSE;
    RETURN;
END_IF
IF (nVifCode < 0) OR (nVifCode > 4) THEN
    FC_DL_MbusVifFieldFrameEncode := FALSE;
    RETURN;
END_IF
IF (nExp10 < -3) OR (nExp10 > 3) THEN
    FC_DL_MbusVifFieldFrameEncode := FALSE;
    RETURN;
END_IF

CASE nDataType OF
0: nDifBase := 16#01;      // 8 位整型
1: nDifBase := 16#02;      // 16 位整型
2: nDifBase := 16#03;      // 24 位整型
3: nDifBase := 16#04;      // 32 位整型
4: nDifBase := 16#09;      // BCD 8
5: nDifBase := 16#0A;      // BCD 16
ELSE
    nDifBase := 16#01;
END_CASE

// 数据字段标志：bit4 表示实际值（非最大/最小记录）
nDif := nDifBase + 16#10;

CASE nVifCode OF
0: nVifBase := 16#13;      // 体积 10^(n-6) m³ 基准
1: nVifBase := 16#04;      // 能量 10^(n-3) Wh 基准
2: nVifBase := 16#2B;      // 功率 10^(n-3) W 基准
3: nVifBase := 16#3B;      // 流量 10^(n-6) m³/h 基准
4: nVifBase := 16#5B;      // 温度 10^(n-3) ℃ 基准
ELSE
    nVifBase := 16#13;
END_CASE

// 倍率以有符号 3 位补码压入低 3 位
IF nExp10 < 0 THEN
    nExpCode := nExp10 + 8;
ELSE
    nExpCode := nExp10;
END_IF
nVif := nVifBase + nExpCode;

FC_DL_MbusVifFieldFrameEncode := TRUE;
END_FUNCTION

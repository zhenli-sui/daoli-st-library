(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3GroupClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 对象组/变体分类：给出类别、单个对象的数据宽度（字节）、是否位打包、
 *   是否存在事件变体。
 *   解析一条响应时必须知道"这个对象占几个字节"，否则范围字段之后的对象值一个都读不对；
 *   而位打包组（组 1/3/10 的变体 1）是 1 位一个对象，按字节读会整体错位 8 倍。
 *   宽度表只覆盖常用变体，未列出返回 bKnown=FALSE。事件变体单独标注，因为禁止事件
 *   （静态轮询）与允许事件（主动上报）两种工作模式下组号选取不同。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.1.1 节 表 4-2~4-8（对象组定义与变体宽度）、
 *                         第 4.5 节（事件对象与 CLASS 数据）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 宽度为该变体单个对象在报文中的字节数（含质量位字节），位打包组返回 0 并置 bBitPacked
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   nGroup     对象组号 [0..255]
//   nVariation 变体号 [0..255]
// 计算口径 / formula（字节宽度）:
//   组 1/3/10 变体 1 = 位打包（每对象 1 位，置 bBitPacked）
//   组 1/10 变体 2 = 1；组 3 变体 2 = 1
//   组 20 变体 1 = 5（32 位+标志）、2 = 3（16 位+标志）、5 = 4、6 = 2
//   组 30 变体 1 = 5、2 = 3、3 = 4、4 = 2、5 = 5（float32）、6 = 9（float64）
//   组 40 同组 30 的 1..4；组 50 变体 1 = 6（48 位时间）
//   组 60 变体 1..4 = 1（类数据位图）
//   组 80 变体 1 = 2（内部指示位图）
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3GroupClassify(nGroup := 30, nVariation := 1,
//           nClassId => nCls, nWidthBytes => nW, bBitPacked => bBP,
//           bHasEvent => bEv, bKnown => bK);
// 扫描周期 / 每解析一个对象头一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3GroupClassify : BOOL
VAR_INPUT
    nGroup     : INT;
    nVariation : INT;
END_VAR
VAR_OUTPUT
    nClassId   : INT;    // 1=二进制输入 2=二进制输出 3=计数器 4=模拟输入 5=模拟输出
                         // 6=时间 7=类数据 8=内部指示 0=未知
    nWidthBytes: INT;
    bBitPacked : BOOL;
    bHasEvent  : BOOL;
    bKnown     : BOOL;
END_VAR

nClassId := 0;
nWidthBytes := 0;
bBitPacked := FALSE;
bHasEvent := FALSE;
bKnown := FALSE;

CASE nGroup OF
    1:
        nClassId := 1;
        bHasEvent := TRUE;
        IF nVariation = 1 THEN
            bBitPacked := TRUE;
            bKnown := TRUE;
        ELSIF nVariation = 2 THEN
            nWidthBytes := 1;
            bKnown := TRUE;
        END_IF;
    3:
        nClassId := 1;
        bHasEvent := TRUE;
        IF nVariation = 1 THEN
            bBitPacked := TRUE;
            bKnown := TRUE;
        ELSIF nVariation = 2 THEN
            nWidthBytes := 1;
            bKnown := TRUE;
        END_IF;
    10:
        nClassId := 2;
        bHasEvent := TRUE;
        IF nVariation = 1 THEN
            bBitPacked := TRUE;
            bKnown := TRUE;
        ELSIF nVariation = 2 THEN
            nWidthBytes := 1;
            bKnown := TRUE;
        END_IF;
    20:
        nClassId := 3;
        bHasEvent := TRUE;
        IF nVariation = 1 THEN
            nWidthBytes := 5;
            bKnown := TRUE;
        ELSIF nVariation = 2 THEN
            nWidthBytes := 3;
            bKnown := TRUE;
        ELSIF nVariation = 5 THEN
            nWidthBytes := 4;
            bKnown := TRUE;
        ELSIF nVariation = 6 THEN
            nWidthBytes := 2;
            bKnown := TRUE;
        END_IF;
    30:
        nClassId := 4;
        bHasEvent := TRUE;
        IF nVariation = 1 THEN
            nWidthBytes := 5;
            bKnown := TRUE;
        ELSIF nVariation = 2 THEN
            nWidthBytes := 3;
            bKnown := TRUE;
        ELSIF nVariation = 3 THEN
            nWidthBytes := 4;
            bKnown := TRUE;
        ELSIF nVariation = 4 THEN
            nWidthBytes := 2;
            bKnown := TRUE;
        ELSIF nVariation = 5 THEN
            nWidthBytes := 5;
            bKnown := TRUE;
        ELSIF nVariation = 6 THEN
            nWidthBytes := 9;
            bKnown := TRUE;
        END_IF;
    40:
        nClassId := 5;
        bHasEvent := TRUE;
        IF nVariation = 1 THEN
            nWidthBytes := 5;
            bKnown := TRUE;
        ELSIF nVariation = 2 THEN
            nWidthBytes := 3;
            bKnown := TRUE;
        ELSIF nVariation = 3 THEN
            nWidthBytes := 4;
            bKnown := TRUE;
        ELSIF nVariation = 4 THEN
            nWidthBytes := 2;
            bKnown := TRUE;
        END_IF;
    50:
        nClassId := 6;
        IF nVariation = 1 THEN
            nWidthBytes := 6;
            bKnown := TRUE;
        END_IF;
    60:
        nClassId := 7;
        IF (nVariation >= 1) AND (nVariation <= 4) THEN
            nWidthBytes := 1;
            bKnown := TRUE;
        END_IF;
    80:
        nClassId := 8;
        IF nVariation = 1 THEN
            nWidthBytes := 2;
            bKnown := TRUE;
        END_IF;
ELSE
    nClassId := 0;
END_CASE;

FC_DL_Dnp3GroupClassify := bKnown;
END_FUNCTION

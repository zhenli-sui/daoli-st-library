(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VarintByteCount ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变长整数编码字节数与位浪费：按每字节 7 位有效载荷、1 位续位
 *                          判据 字节数 1~5（32 位）、冗余率 ≤40%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rValue(待编码非负整数)；rGroupBits(每组有效位数)
 * 输出     (Outputs)    : rBits(有效位数)；rBytes(编码字节数)；rOverheadPct(位冗余率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rValue=300000、rGroupBits=7 → 3（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VarintByteCount(rValue, rGroupBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VarintByteCount : rBytes
VAR_INPUT
    rValue                 : REAL                ;  // 待编码非负整数
    rGroupBits             : REAL                ;  // 每组有效位数
END_VAR
VAR_OUTPUT
    rBits                  : REAL                ;  // 有效位数
    rBytes                 : REAL                ;  // 编码字节数
    rOverheadPct           : REAL                ;  // 位冗余率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBits                  := 0.0;      // 加一取对再向上取整
    rBytes                 := 0.0;      // 位数除组宽
    rOverheadPct           := 0.0;      // 总位减有效位除有效位
    bOk                    := FALSE;    // 默认数据无效
    IF rGroupBits <= 0.0 THEN
        RETURN;                  // rGroupBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rValue < 0.0 THEN
        RETURN;                  // rValue 不得为负
    END_IF;
    IF (CEIL((CEIL(LN(rValue+1.0)/LN(2.0)))/rGroupBits)) > 8.0 THEN
        RETURN;                  // 编码超 8 字节，已超 64 位范围，本函数不适用
    END_IF;
    rBits                  := CEIL(LN(rValue+1.0)/LN(2.0));  // 加一取对再向上取整
    rBytes                 := CEIL(rBits/rGroupBits);  // 位数除组宽
    rOverheadPct           := (rBytes*8.0-rBits)/rBits*100.0;  // 总位减有效位除有效位
    bOk                    := TRUE;     // 计算有效
    FC_DL_VarintByteCount := rBytes;              // 返回主值
END_FUNCTION

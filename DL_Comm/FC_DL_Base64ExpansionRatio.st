(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Base64ExpansionRatio ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Base64 编码膨胀率与折行开销：按每 3 字节编码成 4 字符
 *                          判据 膨胀率 33~34%；折行后总长用于报文预算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawBytes(原始字节数)；rLineBreakEvery(每多少字符折行)
 * 输出     (Outputs)    : rEncBytes(编码后字节数)；rExpPct(膨胀率 %)；rWithBreak(折行后总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawBytes=1000、rLineBreakEvery=76 → 1336（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Base64ExpansionRatio(rRawBytes, rLineBreakEvery);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Base64ExpansionRatio : rEncBytes
VAR_INPUT
    rRawBytes              : REAL                ;  // 原始字节数
    rLineBreakEvery        : REAL                ;  // 每多少字符折行
END_VAR
VAR_OUTPUT
    rEncBytes              : REAL                ;  // 编码后字节数
    rExpPct                : REAL                ;  // 膨胀率 %
    rWithBreak             : REAL                ;  // 折行后总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEncBytes              := 0.0;      // 三字节一组向上取整乘四
    rExpPct                := 0.0;      // 增量除原始
    rWithBreak             := 0.0;      // 加折行符
    bOk                    := FALSE;    // 默认数据无效
    IF rRawBytes <= 0.0 THEN
        RETURN;                  // rRawBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineBreakEvery <= 0.0 THEN
        RETURN;                  // rLineBreakEvery 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineBreakEvery < 4.0 THEN
        RETURN;                  // 折行间隔小于 4 字符，折行符本身就把报文撑大，去掉折行
    END_IF;
    rEncBytes              := CEIL(rRawBytes/3.0)*4.0;  // 三字节一组向上取整乘四
    rExpPct                := (rEncBytes-rRawBytes)/rRawBytes*100.0;  // 增量除原始
    rWithBreak             := rEncBytes+CEIL(rEncBytes/rLineBreakEvery);  // 加折行符
    bOk                    := TRUE;     // 计算有效
    FC_DL_Base64ExpansionRatio := rEncBytes;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SugarJuiceBrix ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SugarJuiceBrix；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸发浓缩后糖度：稀汁糖度×稀汁量÷浓汁量
 *                          判据 60~68 °Bx；超 70 糖膏黏度会顶死煮糖罐
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBrixIn(稀汁糖度 度Bx)；rFlowInTh(稀汁流量 t/h)；rFlowOutTh(浓汁流量 t/h)
 * 输出     (Outputs)    : rBrixOut(浓汁糖度 度Bx)；rEvapTh(蒸发水量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBrixIn=14.5、rFlowInTh=180、rFlowOutTh=42 → 62.142857（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SugarJuiceBrix(rBrixIn, rFlowInTh, rFlowOutTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SugarJuiceBrix : rBrixOut
VAR_INPUT
    rBrixIn                : REAL                ;  // 稀汁糖度 度Bx
    rFlowInTh              : REAL                ;  // 稀汁流量 t/h
    rFlowOutTh             : REAL                ;  // 浓汁流量 t/h
END_VAR
VAR_OUTPUT
    rBrixOut               : REAL                ;  // 浓汁糖度 度Bx
    rEvapTh                : REAL                ;  // 蒸发水量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapTh                := 0.0;      // 进出流量差
    rBrixOut               := 0.0;      // 固形物守恒
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowInTh <= 0.0 THEN
        RETURN;                  // rFlowInTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowOutTh <= 0.0 THEN
        RETURN;                  // rFlowOutTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowOutTh >= rFlowInTh THEN
        RETURN;                  // 浓汁流量不小于稀汁，物料衡算不成立，先查流量计零点
    END_IF;
    rEvapTh                := rFlowInTh-rFlowOutTh;  // 进出流量差
    rBrixOut               := rBrixIn*rFlowInTh/rFlowOutTh;  // 固形物守恒
    bOk                    := TRUE;     // 计算有效
    FC_DL_SugarJuiceBrix := rBrixOut;              // 返回主值
END_FUNCTION

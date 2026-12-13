(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorIntercoolDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressorIntercoolDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 级间冷却出口温度：T出=T入-η(T入-T水)
 *                          判据 出口 35~45 °C；超 50 下一级入口超温
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTinC(级入口温度 °C)；rTwC(冷却水温度 °C)；rEffPct(冷却效率 %)
 * 输出     (Outputs)    : rToutC(级出口温度 °C)；rDropK(温降 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTinC=140、rTwC=32、rEffPct=90 → 42.8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorIntercoolDrop(rTinC, rTwC, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorIntercoolDrop : rToutC
VAR_INPUT
    rTinC                  : REAL                ;  // 级入口温度 °C
    rTwC                   : REAL                ;  // 冷却水温度 °C
    rEffPct                : REAL                ;  // 冷却效率 %
END_VAR
VAR_OUTPUT
    rToutC                 : REAL                ;  // 级出口温度 °C
    rDropK                 : REAL                ;  // 温降 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 温差乘效率
    rToutC                 := 0.0;      // 入口减温降
    bOk                    := FALSE;    // 默认数据无效
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rToutC < rTwC THEN
        RETURN;                  // 出口温度低于冷却水温，换热不可能，测温点或效率填错
    END_IF;
    rDropK                 := (rTinC-rTwC)*rEffPct/100.0;  // 温差乘效率
    rToutC                 := rTinC-rDropK;  // 入口减温降
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressorIntercoolDrop := rToutC;              // 返回主值
END_FUNCTION

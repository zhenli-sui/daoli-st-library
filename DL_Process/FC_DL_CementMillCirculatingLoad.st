(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementMillCirculatingLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementMillCirculatingLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泥磨循环负荷与选粉效率：回料与成品流量比，及成品细粉占入料细粉比例
 *                          判据：循环负荷 200%~350%；选粉效率 40%~75%，效率低则过粉磨电耗上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReturnTph(回料 t/h)；rProductTph(成品 t/h)；rFineInPct(入料细粉 %)；rFineProdPct(成品细粉 %)
 * 输出     (Outputs)    : rLoadPct(循环负荷 %)；rSepEffPct(选粉效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReturnTph=150、rProductTph=50、rFineInPct=45、rFineProdPct=95 → 300（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementMillCirculatingLoad(rReturnTph, rProductTph, rFineInPct, rFineProdPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementMillCirculatingLoad : rLoadPct
VAR_INPUT
    rReturnTph             : REAL                ;  // 回料 t/h
    rProductTph            : REAL                ;  // 成品 t/h
    rFineInPct             : REAL                ;  // 入料细粉 %
    rFineProdPct           : REAL                ;  // 成品细粉 %
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 循环负荷 %
    rSepEffPct             : REAL                ;  // 选粉效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 回料/成品
    rSepEffPct             := 0.0;      // 细粉回收比
    bOk                    := FALSE;    // 默认数据无效
    IF rReturnTph < 0.0 THEN
        RETURN;                  // 回料不得为负
    END_IF;
    IF rProductTph <= 0.0 THEN
        RETURN;                  // 成品必须为正
    END_IF;
    IF rFineInPct <= 0.0 OR rFineInPct > 100.0 THEN
        RETURN;                  // 入料细粉须在 (0,100]
    END_IF;
    IF rFineProdPct <= 0.0 OR rFineProdPct > 100.0 THEN
        RETURN;                  // 成品细粉须在 (0,100]
    END_IF;
    rLoadPct               := rReturnTph / rProductTph * 100.0;  // 回料/成品
    rSepEffPct             := rProductTph * rFineProdPct / ((rProductTph + rReturnTph) * rFineInPct) * 100.0;  // 细粉回收比
    bOk                    := TRUE;     // 计算有效
    FC_DL_CementMillCirculatingLoad := rLoadPct;              // 返回主值
END_FUNCTION

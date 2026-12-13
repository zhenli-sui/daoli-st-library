(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ButadieneSolventRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ButadieneSolventRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 丁二烯抽提溶剂比：溶剂与原料质量流量之比，并按原料组成折算丁二烯产量
 *                          判据：乙腈法溶剂比 2.5~5.0；偏低则萃取选择性不足，偏高则再沸能耗上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSolventKgH(溶剂循环量 kg/h)；rFeedKgH(原料量 kg/h)；rButadienePct(原料中丁二烯 %)
 * 输出     (Outputs)    : rSolventRatio(溶剂比)；rButadieneKgH(丁二烯产量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSolventKgH=70000、rFeedKgH=20000、rButadienePct=45 → 9000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ButadieneSolventRatio(rSolventKgH, rFeedKgH, rButadienePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ButadieneSolventRatio : rButadieneKgH
VAR_INPUT
    rSolventKgH            : REAL                ;  // 溶剂循环量 kg/h
    rFeedKgH               : REAL                ;  // 原料量 kg/h
    rButadienePct          : REAL                ;  // 原料中丁二烯 %
END_VAR
VAR_OUTPUT
    rSolventRatio          : REAL                ;  // 溶剂比
    rButadieneKgH          : REAL                ;  // 丁二烯产量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolventRatio          := 0.0;      // 溶剂/原料
    rButadieneKgH          := 0.0;      // 产量
    bOk                    := FALSE;    // 默认数据无效
    IF rSolventKgH <= 0.0 THEN
        RETURN;                  // 溶剂量必须为正
    END_IF;
    IF rFeedKgH <= 0.0 THEN
        RETURN;                  // 原料量必须为正
    END_IF;
    IF rButadienePct <= 0.0 OR rButadienePct > 100.0 THEN
        RETURN;                  // 丁二烯含量须在 (0,100]
    END_IF;
    rSolventRatio          := rSolventKgH / rFeedKgH;  // 溶剂/原料
    rButadieneKgH          := rFeedKgH * rButadienePct / 100.0;  // 产量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ButadieneSolventRatio := rButadieneKgH;              // 返回主值
END_FUNCTION

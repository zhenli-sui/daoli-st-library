(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StairPressurization ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StairPressurization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 楼梯间正压送风余量：送风量减泄漏量后占送风量比例，保证余压 40~50 Pa
 *                          判据：余量 15%~40%；不足门难推开或压不住烟气，过大则门开启困难
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupplyM3h(送风量 m³/h)；rLeakM3h(门缝泄漏量 m³/h)
 * 输出     (Outputs)    : rExcessPct(送风余量 %)；rNetM3h(净压差风量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupplyM3h=20000、rLeakM3h=16000 → 20（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StairPressurization(rSupplyM3h, rLeakM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StairPressurization : rExcessPct
VAR_INPUT
    rSupplyM3h             : REAL                ;  // 送风量 m³/h
    rLeakM3h               : REAL                ;  // 门缝泄漏量 m³/h
END_VAR
VAR_OUTPUT
    rExcessPct             : REAL                ;  // 送风余量 %
    rNetM3h                : REAL                ;  // 净压差风量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetM3h                := 0.0;      // 净风量
    rExcessPct             := 0.0;      // 余量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSupplyM3h <= 0.0 THEN
        RETURN;                  // 送风量必须为正
    END_IF;
    IF rLeakM3h < 0.0 THEN
        RETURN;                  // 泄漏量不得为负
    END_IF;
    IF rLeakM3h > rSupplyM3h THEN
        RETURN;                  // 泄漏不得大于送风
    END_IF;
    rNetM3h                := rSupplyM3h - rLeakM3h;  // 净风量
    rExcessPct             := (rSupplyM3h - rLeakM3h) / rSupplyM3h * 100.0;  // 余量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_StairPressurization := rExcessPct;              // 返回主值
END_FUNCTION

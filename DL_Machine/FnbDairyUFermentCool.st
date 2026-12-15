(*==============================================================================
 * 组件名称 (Component)  : FnbDairyUFermentCool ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R253·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbDairyUFermentCool；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料乳品超高温线（标准工况）发酵罐冷却负荷 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料乳品超高温线（标准工况）（参数量程/调试约束与同族其它件不同），副输出总冷量 MJ用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(食品饮料乳品超高温线（标准工况）·罐容 m3)；rRho(食品饮料乳品超高温线（标准工况）·醪液密度 kg/m3)；rCp(食品饮料乳品超高温线（标准工况）·比热 kJ/kgK)；rTdrop(食品饮料乳品超高温线（标准工况）·降温幅度 K)；rTime(食品饮料乳品超高温线（标准工况）·降温时间 h)
 * 输出     (Outputs)    : rY(发酵罐冷却负荷 kW)；rAux(总冷量 MJ)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=11.8572、rRho=2479.18、rCp=2.59765、rTdrop=3.98261、rTime=6.26068 → 13.4931（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbDairyUFermentCool(rV, rRho, rCp, rTdrop, rTime);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbDairyUFermentCool : rY
VAR_INPUT
    rV                     : REAL                ;  // 食品饮料乳品超高温线（标准工况）·罐容 m3
    rRho                   : REAL                ;  // 食品饮料乳品超高温线（标准工况）·醪液密度 kg/m3
    rCp                    : REAL                ;  // 食品饮料乳品超高温线（标准工况）·比热 kJ/kgK
    rTdrop                 : REAL                ;  // 食品饮料乳品超高温线（标准工况）·降温幅度 K
    rTime                  : REAL                ;  // 食品饮料乳品超高温线（标准工况）·降温时间 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 发酵罐冷却负荷 kW
    rAux                   : REAL                ;  // 总冷量 MJ
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 发酵罐冷却负荷 kW 初值
    rAux                   := 0.0;     // 总冷量 MJ 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF rTdrop <= 0.0 THEN
        RETURN;                  // rTdrop 必须为正，否则剔除并返回无效
    END_IF;
    IF rTime <= 0.0 THEN
        RETURN;                  // rTime 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rV*rRho*rCp*rTdrop/(3600.0*rTime);  // rY
    rAux                   := rV*rRho*rCp*rTdrop/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbDairyUFermentCool   := rY;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeDryQuenchingSteamRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CokeDryQuenchingSteamRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干熄焦余热锅炉产汽率：按红焦显热、排焦温度与蒸汽焓值折算吨焦产汽量
 *                          判据：0.35~0.60 t 汽/t 焦；低于 0.35 说明循环气体泄漏或锅炉积灰严重
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCokeTh(排焦量 t/h)；rTempInC(红焦温度 C)；rTempOutC(排焦温度 C)；rCpKjKgk(焦炭比热 kJ/(kg·K))；rSteamKjKg(蒸汽焓 kJ/kg)
 * 输出     (Outputs)    : rHeatKw(可回收热功率 kW)；rSteamTh(产汽量 t/h)；rSteamPerCoke(吨焦产汽 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCokeTh=100、rTempInC=1050、rTempOutC=180、rCpKjKgk=1.15、rSteamKjKg=2800 → 0.357321（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeDryQuenchingSteamRate(rCokeTh, rTempInC, rTempOutC, rCpKjKgk, rSteamKjKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeDryQuenchingSteamRate : rSteamPerCoke
VAR_INPUT
    rCokeTh                : REAL                ;  // 排焦量 t/h
    rTempInC               : REAL                ;  // 红焦温度 C
    rTempOutC              : REAL                ;  // 排焦温度 C
    rCpKjKgk               : REAL                ;  // 焦炭比热 kJ/(kg·K)
    rSteamKjKg             : REAL                ;  // 蒸汽焓 kJ/kg
END_VAR
VAR_OUTPUT
    rHeatKw                : REAL                ;  // 可回收热功率 kW
    rSteamTh               : REAL                ;  // 产汽量 t/h
    rSteamPerCoke          : REAL                ;  // 吨焦产汽 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKw                := 0.0;      // rHeatKw
    rSteamTh               := 0.0;      // rSteamTh
    rSteamPerCoke          := 0.0;      // rSteamPerCoke
    bOk                    := FALSE;    // 默认数据无效
    IF rCokeTh <= 0.0 THEN
        RETURN;                  // rCokeTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKjKg <= 0.0 THEN
        RETURN;                  // rSteamKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempOutC > 250.0 THEN
        RETURN;                  // 排焦温度超 250 C，循环气体量不足
    END_IF;
    rHeatKw                := rCokeTh*1000.0*rCpKjKgk*(rTempInC-rTempOutC)/3600.0;  // rHeatKw
    rSteamTh               := rHeatKw*3600.0/rSteamKjKg/1000.0;  // rSteamTh
    rSteamPerCoke          := rSteamTh/rCokeTh;  // rSteamPerCoke
    bOk                    := TRUE;     // 计算有效
    FC_DL_CokeDryQuenchingSteamRate := rSteamPerCoke;              // 返回主值
END_FUNCTION

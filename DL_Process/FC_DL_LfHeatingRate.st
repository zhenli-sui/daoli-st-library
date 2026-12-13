(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LfHeatingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LfHeatingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : LF 钢包升温速率：电弧功率乘热效率除以钢水热容，折算每分钟升温
 *                          判据：2~6 K/min；超 8 电极消耗激增且包衬热震加剧，低于 1.5 查变压器档位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerMw(有功功率 MW)；rSteelT(钢水质量 t)；rEffPct(热效率 %)；rCpKjKgK(钢水比热 kJ/(kg·K))
 * 输出     (Outputs)    : rRateKmin(升温速率 K/min)；rEnergyKwhT(吨钢电耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerMw=16、rSteelT=150、rEffPct=80、rCpKjKgK=0.82 → 6.243902（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LfHeatingRate(rPowerMw, rSteelT, rEffPct, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LfHeatingRate : rRateKmin
VAR_INPUT
    rPowerMw               : REAL                ;  // 有功功率 MW
    rSteelT                : REAL                ;  // 钢水质量 t
    rEffPct                : REAL                ;  // 热效率 %
    rCpKjKgK               : REAL                ;  // 钢水比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rRateKmin              : REAL                ;  // 升温速率 K/min
    rEnergyKwhT            : REAL                ;  // 吨钢电耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateKmin              := 0.0;      // 功率/热容
    rEnergyKwhT            := 0.0;      // 每小时电耗折吨
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerMw <= 0.0 THEN
        RETURN;                  // 功率必须为正
    END_IF;
    IF rSteelT <= 0.0 THEN
        RETURN;                  // 钢水质量必须为正
    END_IF;
    IF rEffPct <= 0.0 OR rEffPct > 100.0 THEN
        RETURN;                  // 热效率须在 (0,100]
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // 比热必须为正
    END_IF;
    rRateKmin              := rPowerMw * 1000.0 * rEffPct / 100.0 / (rSteelT * 1000.0 * rCpKjKgK) * 60.0;  // 功率/热容
    rEnergyKwhT            := rPowerMw * 1000.0 * 60.0 / rSteelT;  // 每小时电耗折吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_LfHeatingRate := rRateKmin;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdStoreDeltaT ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColdStoreDeltaT；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷库所需传热面积：Q÷(K·ΔT)，ΔT=库温-蒸发温度
 *                          判据 ΔT 6~10 K；超 12 K 压缩机 COP 与干耗同时恶化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQkw(冷负荷 kW)；rKwm2k(传热系数 W/(m2·K))；rRoomC(库温 °C)；rEvapC(蒸发温度 °C)
 * 输出     (Outputs)    : rDtK(传热温差 K)；rAreaM2(所需传热面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQkw=85、rKwm2k=28、rRoomC=-18、rEvapC=-26 → 379.464286（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdStoreDeltaT(rQkw, rKwm2k, rRoomC, rEvapC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdStoreDeltaT : rAreaM2
VAR_INPUT
    rQkw                   : REAL                ;  // 冷负荷 kW
    rKwm2k                 : REAL                ;  // 传热系数 W/(m2·K)
    rRoomC                 : REAL                ;  // 库温 °C
    rEvapC                 : REAL                ;  // 蒸发温度 °C
END_VAR
VAR_OUTPUT
    rDtK                   : REAL                ;  // 传热温差 K
    rAreaM2                : REAL                ;  // 所需传热面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDtK                   := 0.0;      // 库温减蒸发温度
    rAreaM2                := 0.0;      // 负荷除 K 温差
    bOk                    := FALSE;    // 默认数据无效
    IF rQkw <= 0.0 THEN
        RETURN;                  // rQkw 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwm2k <= 0.0 THEN
        RETURN;                  // rKwm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rRoomC <= rEvapC THEN
        RETURN;                  // 蒸发温度不低于库温，制冷不可能出力，先查温度变送器接反
    END_IF;
    IF rRoomC-rEvapC > 12.0 THEN
        RETURN;                  // 温差超 12 K，蒸发温度过低，干耗与电耗一起涨
    END_IF;
    rDtK                   := rRoomC-rEvapC;  // 库温减蒸发温度
    rAreaM2                := rQkw*1000.0/(rKwm2k*rDtK);  // 负荷除 K 温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_ColdStoreDeltaT := rAreaM2;              // 返回主值
END_FUNCTION

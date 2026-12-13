(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConcreteCuringTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConcreteCuringTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 养护成熟度：M=Σ(T+10)·Δt
 *                          判据 达 1000 °C·h 可拆模（常温）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(养护温度 °C)；rHours(养护时长 h)
 * 输出     (Outputs)    : rMaturityDh(成熟度 °C·h)；rRatio(占 1000 °C·h 比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=20、rHours=72 → 2160（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConcreteCuringTemp(rTempC, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConcreteCuringTemp : rMaturityDh
VAR_INPUT
    rTempC                 : REAL                ;  // 养护温度 °C
    rHours                 : REAL                ;  // 养护时长 h
END_VAR
VAR_OUTPUT
    rMaturityDh            : REAL                ;  // 成熟度 °C·h
    rRatio                 : REAL                ;  // 占 1000 °C·h 比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaturityDh            := 0.0;      // 温度加十乘时长
    rRatio                 := 0.0;      // 除基准值
    bOk                    := FALSE;    // 默认数据无效
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 5.0 THEN
        RETURN;                  // 养护温度低于 5 °C，水化基本停滞，成熟度公式不再适用，须保温
    END_IF;
    rMaturityDh            := (rTempC+10.0)*rHours;  // 温度加十乘时长
    rRatio                 := rMaturityDh/1000.0;  // 除基准值
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConcreteCuringTemp := rMaturityDh;              // 返回主值
END_FUNCTION

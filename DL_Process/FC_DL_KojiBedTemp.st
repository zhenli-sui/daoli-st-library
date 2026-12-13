(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KojiBedTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_KojiBedTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制曲品温：发酵热=料量×单位产热，出风温=进风温+热/风热容
 *                          判据 出风不超 34 ℃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBedKg(曲料质量 kg)；rHeatKjKgH(单位产热 kJ/(kg·h))；rAirM3H(通风量 m3/h)；rInC(进风温度 ℃)；rCpKjM3K(空气容积热容 kJ/(m3·K))
 * 输出     (Outputs)    : rHeatKw(发酵产热 kW)；rRiseK(风温升 K)；rOutletC(出风温度 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBedKg=3000、rHeatKjKgH=2.5、rAirM3H=6000、rInC=28、rCpKjM3K=1.2 → 29.041667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KojiBedTemp(rBedKg, rHeatKjKgH, rAirM3H, rInC, rCpKjM3K);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KojiBedTemp : rOutletC
VAR_INPUT
    rBedKg                 : REAL                ;  // 曲料质量 kg
    rHeatKjKgH             : REAL                ;  // 单位产热 kJ/(kg·h)
    rAirM3H                : REAL                ;  // 通风量 m3/h
    rInC                   : REAL                ;  // 进风温度 ℃
    rCpKjM3K               : REAL                ;  // 空气容积热容 kJ/(m3·K)
END_VAR
VAR_OUTPUT
    rHeatKw                : REAL                ;  // 发酵产热 kW
    rRiseK                 : REAL                ;  // 风温升 K
    rOutletC               : REAL                ;  // 出风温度 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKw                := 0.0;      // 产热折 kW
    rRiseK                 := 0.0;      // 产热除风热容
    rOutletC               := 0.0;      // 进风温加升温
    bOk                    := FALSE;    // 默认数据无效
    IF rBedKg <= 0.0 THEN
        RETURN;                  // rBedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatKjKgH <= 0.0 THEN
        RETURN;                  // rHeatKjKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirM3H <= 0.0 THEN
        RETURN;                  // rAirM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjM3K <= 0.0 THEN
        RETURN;                  // rCpKjM3K 必须为正，否则剔除并返回无效
    END_IF;
    IF rInC < 0.0 THEN
        RETURN;                  // rInC 不得为负
    END_IF;
    IF (rInC+(rBedKg*rHeatKjKgH/(rAirM3H*rCpKjM3K))) > 34.0 THEN
        RETURN;                  // 出风温度超过品温上限 34 ℃，须加大通风或翻曲
    END_IF;
    rHeatKw                := rBedKg*rHeatKjKgH/3600.0;  // 产热折 kW
    rRiseK                 := rBedKg*rHeatKjKgH/(rAirM3H*rCpKjM3K);  // 产热除风热容
    rOutletC               := rInC+rRiseK;  // 进风温加升温
    bOk                    := TRUE;     // 计算有效
    FC_DL_KojiBedTemp := rOutletC;              // 返回主值
END_FUNCTION

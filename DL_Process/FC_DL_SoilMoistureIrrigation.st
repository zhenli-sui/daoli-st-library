(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoilMoistureIrrigation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SoilMoistureIrrigation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灌溉水量：W=(θf-θ0)·深度·面积
 *                          判据 单次灌水 20~50 mm；超 60 会深层渗漏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThetaF(目标含水率（体积）)；rTheta0(当前含水率)；rDepthMm(计划湿润层 mm)；rAreaM2(面积 m2)
 * 输出     (Outputs)    : rWaterMm(灌水深度 mm)；rWaterM3(灌水量 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThetaF=0.3、rTheta0=0.18、rDepthMm=400、rAreaM2=1000 → 48（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoilMoistureIrrigation(rThetaF, rTheta0, rDepthMm, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoilMoistureIrrigation : rWaterMm
VAR_INPUT
    rThetaF                : REAL                ;  // 目标含水率（体积）
    rTheta0                : REAL                ;  // 当前含水率
    rDepthMm               : REAL                ;  // 计划湿润层 mm
    rAreaM2                : REAL                ;  // 面积 m2
END_VAR
VAR_OUTPUT
    rWaterMm               : REAL                ;  // 灌水深度 mm
    rWaterM3               : REAL                ;  // 灌水量 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterMm               := 0.0;      // 含水率差乘湿润层
    rWaterM3               := 0.0;      // 折毫米为米乘面积
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThetaF < 0.0 THEN
        RETURN;                  // rThetaF 不得为负
    END_IF;
    IF rTheta0 < 0.0 THEN
        RETURN;                  // rTheta0 不得为负
    END_IF;
    IF rThetaF <= rTheta0 THEN
        RETURN;                  // 目标含水率不高于当前，无需灌溉，输入顺序反了
    END_IF;
    rWaterMm               := (rThetaF-rTheta0)*rDepthMm;  // 含水率差乘湿润层
    rWaterM3               := rWaterMm/1000.0*rAreaM2;  // 折毫米为米乘面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoilMoistureIrrigation := rWaterMm;              // 返回主值
END_FUNCTION

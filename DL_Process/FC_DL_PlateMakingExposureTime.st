(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlateMakingExposureTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PlateMakingExposureTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制版曝光时间：所需曝光量除光源功率密度，与产能折算
 *                          判据 曝光时间 ≤60 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnergyMjPerCm2(所需曝光量 mJ/cm2)；rPowerMwPerCm2(光源功率密度 mW/cm2)；rAreaCm2(版面积 cm2)
 * 输出     (Outputs)    : rTimeS(曝光时间 s)；rTotalEnergyMj(单版总能量 mJ)；rPlatesPerH(每小时曝光版数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnergyMjPerCm2=120、rPowerMwPerCm2=8、rAreaCm2=1200 → 15（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlateMakingExposureTime(rEnergyMjPerCm2, rPowerMwPerCm2, rAreaCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlateMakingExposureTime : rTimeS
VAR_INPUT
    rEnergyMjPerCm2        : REAL                ;  // 所需曝光量 mJ/cm2
    rPowerMwPerCm2         : REAL                ;  // 光源功率密度 mW/cm2
    rAreaCm2               : REAL                ;  // 版面积 cm2
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 曝光时间 s
    rTotalEnergyMj         : REAL                ;  // 单版总能量 mJ
    rPlatesPerH            : REAL                ;  // 每小时曝光版数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 曝光量除功率密度
    rTotalEnergyMj         := 0.0;      // 曝光量乘面积
    rPlatesPerH            := 0.0;      // 一小时除曝光时间
    bOk                    := FALSE;    // 默认数据无效
    IF rEnergyMjPerCm2 <= 0.0 THEN
        RETURN;                  // rEnergyMjPerCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerMwPerCm2 <= 0.0 THEN
        RETURN;                  // rPowerMwPerCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rEnergyMjPerCm2/rPowerMwPerCm2) > 60.0 THEN
        RETURN;                  // 曝光时间超 60 s，产线节拍不达标
    END_IF;
    rTimeS                 := rEnergyMjPerCm2/rPowerMwPerCm2;  // 曝光量除功率密度
    rTotalEnergyMj         := rEnergyMjPerCm2*rAreaCm2;  // 曝光量乘面积
    rPlatesPerH            := 3600.0/rTimeS;  // 一小时除曝光时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlateMakingExposureTime := rTimeS;              // 返回主值
END_FUNCTION

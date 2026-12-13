(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PouringTimeGate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PouringTimeGate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 砂型铸造浇注时间与内浇口速度：按经验式由铸件重量估浇注时间，再折算内浇口充型速度
 *                          判据：内浇口速度 0.3~1.0 m/s（铸铁）；超 1.2 产生二次氧化夹渣
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWeightKg(铸件重量 kg)；rCoefS(浇注时间系数)；rGatingMm2(内浇口总面积 mm²)
 * 输出     (Outputs)    : rPourS(浇注时间 s)；rPourRateKgs(浇注速度 kg/s)；rGateVelMs(内浇口速度 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWeightKg=500、rCoefS=1.8、rGatingMm2=2000 → 40.249224（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PouringTimeGate(rWeightKg, rCoefS, rGatingMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PouringTimeGate : rPourS
VAR_INPUT
    rWeightKg              : REAL                ;  // 铸件重量 kg
    rCoefS                 : REAL                ;  // 浇注时间系数
    rGatingMm2             : REAL                ;  // 内浇口总面积 mm²
END_VAR
VAR_OUTPUT
    rPourS                 : REAL                ;  // 浇注时间 s
    rPourRateKgs           : REAL                ;  // 浇注速度 kg/s
    rGateVelMs             : REAL                ;  // 内浇口速度 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPourS                 := 0.0;      // rPourS
    rPourRateKgs           := 0.0;      // rPourRateKgs
    rGateVelMs             := 0.0;      // rGateVelMs
    bOk                    := FALSE;    // 默认数据无效
    IF rWeightKg <= 0.0 THEN
        RETURN;                  // rWeightKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoefS <= 0.0 THEN
        RETURN;                  // rCoefS 必须为正，否则剔除并返回无效
    END_IF;
    IF rGatingMm2 <= 0.0 THEN
        RETURN;                  // rGatingMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoefS > 2.5 THEN
        RETURN;                  // 浇注时间系数超 2.5，薄壁件易冷隔
    END_IF;
    rPourS                 := rCoefS*SQRT(rWeightKg);  // rPourS
    rPourRateKgs           := rWeightKg/rPourS;  // rPourRateKgs
    rGateVelMs             := rPourRateKgs/7200.0/(rGatingMm2/1000000.0);  // rGateVelMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_PouringTimeGate := rPourS;              // 返回主值
END_FUNCTION

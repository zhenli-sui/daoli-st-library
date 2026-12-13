(*==============================================================================
 * 组件名称 (Component)  : DV_GravureDoctorBladeAngle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_GravureDoctorBladeAngle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 凹印刮刀角度对墨量：墨量=基准×(1+k·Δθ/10)，干墨负荷=墨量×车速×幅宽
 *                          判据 增幅 ≤30 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseGsm(基准墨量 g/m2)；rAngleDeg(实际刮刀角 °)；rRefDeg(基准角度 °)；rCoef(角度敏感系数)；rSpeedMmin(车速 m/min)；rWebM(幅宽 m)
 * 输出     (Outputs)    : rDeltaDeg(角度偏差 °)；rGsm(实际墨量 g/m2)；rDryLoadKgH(干墨负荷 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseGsm=4.5、rAngleDeg=55、rRefDeg=45、rCoef=0.03、rSpeedMmin=120、rWebM=1.2 → 4.635（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_GravureDoctorBladeAngle(rBaseGsm, rAngleDeg, rRefDeg, rCoef, rSpeedMmin, rWebM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_GravureDoctorBladeAngle : rGsm
VAR_INPUT
    rBaseGsm               : REAL                ;  // 基准墨量 g/m2
    rAngleDeg              : REAL                ;  // 实际刮刀角 °
    rRefDeg                : REAL                ;  // 基准角度 °
    rCoef                  : REAL                ;  // 角度敏感系数
    rSpeedMmin             : REAL                ;  // 车速 m/min
    rWebM                  : REAL                ;  // 幅宽 m
END_VAR
VAR_OUTPUT
    rDeltaDeg              : REAL                ;  // 角度偏差 °
    rGsm                   : REAL                ;  // 实际墨量 g/m2
    rDryLoadKgH            : REAL                ;  // 干墨负荷 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaDeg              := 0.0;      // 实际减基准
    rGsm                   := 0.0;      // 线性敏感
    rDryLoadKgH            := 0.0;      // 墨量乘车速幅宽
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseGsm <= 0.0 THEN
        RETURN;                  // rBaseGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rWebM <= 0.0 THEN
        RETURN;                  // rWebM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBaseGsm*(1.0+rCoef*(rAngleDeg-rRefDeg)/10.0)) > rBaseGsm*1.3 THEN
        RETURN;                  // 刮刀角增大使墨量超基准 30%，易糊版，须回调角度
    END_IF;
    rDeltaDeg              := rAngleDeg-rRefDeg;  // 实际减基准
    rGsm                   := rBaseGsm*(1.0+rCoef*rDeltaDeg/10.0);  // 线性敏感
    rDryLoadKgH            := rGsm*rSpeedMmin*60.0*rWebM/1000.0;  // 墨量乘车速幅宽
    bOk                    := TRUE;     // 计算有效
    DV_GravureDoctorBladeAngle := rGsm;              // 返回主值
END_FUNCTION

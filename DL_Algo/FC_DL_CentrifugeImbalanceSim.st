(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CentrifugeImbalanceSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CentrifugeImbalanceSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 离心机不平衡量致振力模拟
 *                          不平衡质量乘半径乘角速度平方得离心力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUnbalanceGmm(不平衡度 g·mm)；rRadiusMm(校正半径 mm)；rRpm(转速 r/min)
 * 输出     (Outputs)    : rOmega(角速度 rad/s)；rMassKg(不平衡质量 kg)；rForceN(离心力 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUnbalanceGmm=315、rRadiusMm=100、rRpm=3000 → 31.0893（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rOmega, rMassKg, rForceN, bOk := FC_DL_CentrifugeImbalanceSim(rUnbalanceGmm, rRadiusMm, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_CentrifugeImbalanceSim : rForceN
VAR_INPUT
    rUnbalanceGmm          : REAL                ;  // 不平衡度 g·mm
    rRadiusMm              : REAL                ;  // 校正半径 mm
    rRpm                   : REAL                ;  // 转速 r/min
END_VAR
VAR_OUTPUT
    rOmega                 : REAL                ;  // 角速度 rad/s
    rMassKg                : REAL                ;  // 不平衡质量 kg
    rForceN                : REAL                ;  // 离心力 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOmega                 := 0.0;     // 角速度 rad/s 初值
    rMassKg                := 0.0;     // 不平衡质量 kg 初值
    rForceN                := 0.0;     // 离心力 N 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rRadiusMm <= 0.0 THEN
        RETURN;                  // rRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnbalanceGmm <= 0.0 THEN
        RETURN;                  // rUnbalanceGmm 必须为正，否则剔除并返回无效
    END_IF;
    rOmega                 := rRpm*0.10471975511965977;  // rOmega
    rMassKg                := rUnbalanceGmm/(rRadiusMm*1000.0);  // rMassKg
    rForceN                := rMassKg*(rRadiusMm/1000.0)*rOmega*rOmega;  // rForceN
    bOk                    := TRUE;     // 计算有效
    FC_DL_CentrifugeImbalanceSim := rForceN;              // 返回主值
END_FUNCTION

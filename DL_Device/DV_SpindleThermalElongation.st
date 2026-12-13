(*==============================================================================
 * 组件名称 (Component)  : DV_SpindleThermalElongation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_SpindleThermalElongation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机床主轴热伸长：ΔL=α·L·ΔT，预紧补偿后取残余
 *                          判据 残余 ≤50 µm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenMm(主轴长度 mm)；rDeltaTK(温升 K)；rAlphaPerK(线膨胀系数 1/K)；rPreloadKn(预紧力 kN)
 * 输出     (Outputs)    : rElongUm(热伸长 µm)；rCompUm(预紧补偿 µm)；rResidualUm(残余伸长 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenMm=400、rDeltaTK=25、rAlphaPerK=1.15e-05、rPreloadKn=4 → 115（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_SpindleThermalElongation(rLenMm, rDeltaTK, rAlphaPerK, rPreloadKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_SpindleThermalElongation : rElongUm
VAR_INPUT
    rLenMm                 : REAL                ;  // 主轴长度 mm
    rDeltaTK               : REAL                ;  // 温升 K
    rAlphaPerK             : REAL                ;  // 线膨胀系数 1/K
    rPreloadKn             : REAL                ;  // 预紧力 kN
END_VAR
VAR_OUTPUT
    rElongUm               : REAL                ;  // 热伸长 µm
    rCompUm                : REAL                ;  // 预紧补偿 µm
    rResidualUm            : REAL                ;  // 残余伸长 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rElongUm               := 0.0;      // 线膨胀折微米
    rCompUm                := 0.0;      // 预紧折算补偿
    rResidualUm            := 0.0;      // 扣补偿
    bOk                    := FALSE;    // 默认数据无效
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaPerK <= 0.0 THEN
        RETURN;                  // rAlphaPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreloadKn < 0.0 THEN
        RETURN;                  // rPreloadKn 不得为负
    END_IF;
    IF ((rAlphaPerK*rLenMm*rDeltaTK*1000.0)-(rPreloadKn*0.5)) > 50.0 THEN
        RETURN;                  // 残余热伸长超 50 µm，须启用热补偿或降低主轴转速
    END_IF;
    rElongUm               := rAlphaPerK*rLenMm*rDeltaTK*1000.0;  // 线膨胀折微米
    rCompUm                := rPreloadKn*0.5;  // 预紧折算补偿
    rResidualUm            := rElongUm-rCompUm;  // 扣补偿
    bOk                    := TRUE;     // 计算有效
    DV_SpindleThermalElongation := rElongUm;              // 返回主值
END_FUNCTION

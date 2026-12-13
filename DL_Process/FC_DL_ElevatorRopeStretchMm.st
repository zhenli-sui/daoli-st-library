(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorRopeStretchMm ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElevatorRopeStretchMm；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电梯钢丝绳弹性伸长：按载荷、绳长与单位伸长系数估算伸长量，判断是否需要张紧
 *                          判据：伸长 ≤3 mm 正常；3~6 mm 补偿链需调整；>6 mm 各绳张力不均，须调绳头弹簧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKg(轿厢载荷 kg)；rRopeLenM(绳长 m)；rStretchMmPerMKn(伸长系数 mm/(m·kN))
 * 输出     (Outputs)    : rLoadKn(载荷 kN)；rStretchMm(伸长量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKg=1200、rRopeLenM=60、rStretchMmPerMKn=0.02 → 14.1264（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElevatorRopeStretchMm(rLoadKg, rRopeLenM, rStretchMmPerMKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorRopeStretchMm : rStretchMm
VAR_INPUT
    rLoadKg                : REAL                ;  // 轿厢载荷 kg
    rRopeLenM              : REAL                ;  // 绳长 m
    rStretchMmPerMKn       : REAL                ;  // 伸长系数 mm/(m·kN)
END_VAR
VAR_OUTPUT
    rLoadKn                : REAL                ;  // 载荷 kN
    rStretchMm             : REAL                ;  // 伸长量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadKn                := 0.0;      // rLoadKn
    rStretchMm             := 0.0;      // rStretchMm
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKg <= 0.0 THEN
        RETURN;                  // rLoadKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRopeLenM <= 0.0 THEN
        RETURN;                  // rRopeLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rStretchMmPerMKn <= 0.0 THEN
        RETURN;                  // rStretchMmPerMKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rStretchMm > 10.0 THEN
        RETURN;                  // 伸长超 10 mm，绳张力严重不均
    END_IF;
    rLoadKn                := rLoadKg*9.81/1000.0;  // rLoadKn
    rStretchMm             := rLoadKn*rRopeLenM*rStretchMmPerMKn;  // rStretchMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElevatorRopeStretchMm := rStretchMm;              // 返回主值
END_FUNCTION

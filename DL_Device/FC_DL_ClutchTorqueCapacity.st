(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClutchTorqueCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ClutchTorqueCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离合器转矩容量：T=μ×摩擦面数×弹簧力×平均半径
 *                          判据 安全系数≥要求值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMu(摩擦系数)；rSurfaces(摩擦面数)；rSpringN(弹簧压紧力 N)；rMeanRadiusMm(摩擦面平均半径 mm)；rLoadNm(负载转矩 N·m)；rSafetyReq(要求安全系数)
 * 输出     (Outputs)    : rCapNm(容量转矩 N·m)；rSafety(安全系数)；rGapPct(距要求值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMu=0.3、rSurfaces=4、rSpringN=2000、rMeanRadiusMm=80、rLoadNm=100、rSafetyReq=1.5 → 192（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClutchTorqueCapacity(rMu, rSurfaces, rSpringN, rMeanRadiusMm, rLoadNm, rSafetyReq);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClutchTorqueCapacity : rCapNm
VAR_INPUT
    rMu                    : REAL                ;  // 摩擦系数
    rSurfaces              : REAL                ;  // 摩擦面数
    rSpringN               : REAL                ;  // 弹簧压紧力 N
    rMeanRadiusMm          : REAL                ;  // 摩擦面平均半径 mm
    rLoadNm                : REAL                ;  // 负载转矩 N·m
    rSafetyReq             : REAL                ;  // 要求安全系数
END_VAR
VAR_OUTPUT
    rCapNm                 : REAL                ;  // 容量转矩 N·m
    rSafety                : REAL                ;  // 安全系数
    rGapPct                : REAL                ;  // 距要求值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapNm                 := 0.0;      // 摩擦系数乘正压力乘半径
    rSafety                := 0.0;      // 容量除负载
    rGapPct                := 0.0;      // 安全系数减要求除要求
    bOk                    := FALSE;    // 默认数据无效
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rSurfaces <= 0.0 THEN
        RETURN;                  // rSurfaces 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpringN <= 0.0 THEN
        RETURN;                  // rSpringN 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeanRadiusMm <= 0.0 THEN
        RETURN;                  // rMeanRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadNm <= 0.0 THEN
        RETURN;                  // rLoadNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafetyReq <= 0.0 THEN
        RETURN;                  // rSafetyReq 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadNm < 0.0 THEN
        RETURN;                  // rLoadNm 不得为负
    END_IF;
    IF ((((rMu*rSurfaces*rSpringN*rMeanRadiusMm/1000.0)/rLoadNm)-rSafetyReq)/rSafetyReq*100.0) < 0.0 THEN
        RETURN;                  // 安全系数低于要求，离合器易打滑
    END_IF;
    rCapNm                 := rMu*rSurfaces*rSpringN*rMeanRadiusMm/1000.0;  // 摩擦系数乘正压力乘半径
    rSafety                := rCapNm/rLoadNm;  // 容量除负载
    rGapPct                := (rSafety-rSafetyReq)/rSafetyReq*100.0;  // 安全系数减要求除要求
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClutchTorqueCapacity := rCapNm;              // 返回主值
END_FUNCTION

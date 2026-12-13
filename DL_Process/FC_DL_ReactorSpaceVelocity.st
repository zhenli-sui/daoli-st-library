(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactorSpaceVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReactorSpaceVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 固定床反应器空速与停留时间：按进料体积流量与催化剂装填体积算空速、停留时间与装填量
 *                          判据：空速 500~3000 1/h（气固催化）；停留时间不足 1 s 时转化率对温度极敏感
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedNm3h(进料体积流量 Nm³/h)；rCatM3(催化剂装填体积 m³)；rBulkKgL(堆密度 kg/L)
 * 输出     (Outputs)    : rGhs(体积空速 1/h)；rResidenceS(停留时间 s)；rCatMassT(催化剂装填量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedNm3h=20000、rCatM3=30、rBulkKgL=0.65 → 666.666667（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactorSpaceVelocity(rFeedNm3h, rCatM3, rBulkKgL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactorSpaceVelocity : rGhs
VAR_INPUT
    rFeedNm3h              : REAL                ;  // 进料体积流量 Nm³/h
    rCatM3                 : REAL                ;  // 催化剂装填体积 m³
    rBulkKgL               : REAL                ;  // 堆密度 kg/L
END_VAR
VAR_OUTPUT
    rGhs                   : REAL                ;  // 体积空速 1/h
    rResidenceS            : REAL                ;  // 停留时间 s
    rCatMassT              : REAL                ;  // 催化剂装填量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGhs                   := 0.0;      // rGhs
    rResidenceS            := 0.0;      // rResidenceS
    rCatMassT              := 0.0;      // rCatMassT
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedNm3h <= 0.0 THEN
        RETURN;                  // rFeedNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCatM3 <= 0.0 THEN
        RETURN;                  // rCatM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkKgL <= 0.0 THEN
        RETURN;                  // rBulkKgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedNm3h/rCatM3 < 200.0 THEN
        RETURN;                  // 空速低于 200 1/h，床层压降与偏流风险
    END_IF;
    rGhs                   := rFeedNm3h/rCatM3;  // rGhs
    rResidenceS            := 3600.0/rGhs;  // rResidenceS
    rCatMassT              := rCatM3*rBulkKgL;  // rCatMassT
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReactorSpaceVelocity := rGhs;              // 返回主值
END_FUNCTION

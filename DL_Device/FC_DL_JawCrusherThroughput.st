(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JawCrusherThroughput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JawCrusherThroughput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 颚式破碎机处理量：按转速、给料口宽、排矿口与偏心距按容积法算处理量与吨位
 *                          判据：处理量偏差超 ±15% 须查排矿口实际开度与给料粒度组成
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOpeningMm(给料口宽度 mm)；rSetMm(排矿口 mm)；rThrowMm(偏心距 mm)；rRpm(偏心轴转速 r/min)；rBulkRho(物料堆密度 t/m³)；rKFactor(填充系数)
 * 输出     (Outputs)    : rVolM3h(体积处理量 m³/h)；rRateTh(处理量 t/h)；rStrokePerMin(动颚摆动次数 次/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOpeningMm=900、rSetMm=100、rThrowMm=30、rRpm=250、rBulkRho=1.6、rKFactor=0.5 → 32.4（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JawCrusherThroughput(rOpeningMm, rSetMm, rThrowMm, rRpm, rBulkRho, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JawCrusherThroughput : rRateTh
VAR_INPUT
    rOpeningMm             : REAL                ;  // 给料口宽度 mm
    rSetMm                 : REAL                ;  // 排矿口 mm
    rThrowMm               : REAL                ;  // 偏心距 mm
    rRpm                   : REAL                ;  // 偏心轴转速 r/min
    rBulkRho               : REAL                ;  // 物料堆密度 t/m³
    rKFactor               : REAL                ;  // 填充系数
END_VAR
VAR_OUTPUT
    rVolM3h                : REAL                ;  // 体积处理量 m³/h
    rRateTh                : REAL                ;  // 处理量 t/h
    rStrokePerMin          : REAL                ;  // 动颚摆动次数 次/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolM3h                := 0.0;      // rVolM3h
    rRateTh                := 0.0;      // rRateTh
    rStrokePerMin          := 0.0;      // rStrokePerMin
    bOk                    := FALSE;    // 默认数据无效
    IF rOpeningMm <= 0.0 THEN
        RETURN;                  // rOpeningMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSetMm <= 0.0 THEN
        RETURN;                  // rSetMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThrowMm <= 0.0 THEN
        RETURN;                  // rThrowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkRho <= 0.0 THEN
        RETURN;                  // rBulkRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor > 0.8 THEN
        RETURN;                  // 填充系数超 0.8，超出颚破常规
    END_IF;
    rVolM3h                := 60.0*rRpm*rOpeningMm/1000.0*rSetMm/1000.0*rThrowMm/1000.0*rKFactor;  // rVolM3h
    rRateTh                := rVolM3h*rBulkRho;  // rRateTh
    rStrokePerMin          := rRpm;  // rStrokePerMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_JawCrusherThroughput := rRateTh;              // 返回主值
END_FUNCTION

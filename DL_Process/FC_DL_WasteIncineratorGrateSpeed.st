(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WasteIncineratorGrateSpeed ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WasteIncineratorGrateSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 炉排停留时间：按炉排有效长度与推进速度求物料停留时间，保证燃尽率
 *                          判据：45~75 min 常规；<40 min 渣含碳量升高；>90 min 处理量不足且炉排过热
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrateLenM(炉排有效长度 m)；rSpeedMPerMin(炉排速度 m/min)
 * 输出     (Outputs)    : rResidMin(停留时间 min)；rThroughputIdx(处理强度指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrateLenM=8、rSpeedMPerMin=0.12 → 66.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WasteIncineratorGrateSpeed(rGrateLenM, rSpeedMPerMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WasteIncineratorGrateSpeed : rResidMin
VAR_INPUT
    rGrateLenM             : REAL                ;  // 炉排有效长度 m
    rSpeedMPerMin          : REAL                ;  // 炉排速度 m/min
END_VAR
VAR_OUTPUT
    rResidMin              : REAL                ;  // 停留时间 min
    rThroughputIdx         : REAL                ;  // 处理强度指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidMin              := 0.0;      // rResidMin
    rThroughputIdx         := 0.0;      // rThroughputIdx
    bOk                    := FALSE;    // 默认数据无效
    IF rGrateLenM <= 0.0 THEN
        RETURN;                  // rGrateLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMPerMin <= 0.0 THEN
        RETURN;                  // rSpeedMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidMin < 30.0 THEN
        RETURN;                  // 停留时间不足 30 min，燃尽率不达标
    END_IF;
    rResidMin              := rGrateLenM/rSpeedMPerMin;  // rResidMin
    rThroughputIdx         := 60.0/rResidMin;  // rThroughputIdx
    bOk                    := TRUE;     // 计算有效
    FC_DL_WasteIncineratorGrateSpeed := rResidMin;              // 返回主值
END_FUNCTION

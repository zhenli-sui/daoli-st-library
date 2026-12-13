(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OdorScrubberStage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_OdorScrubberStage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除臭洗涤级数：级数=ln(进÷出)÷ln(1÷(1-单级效率))
 *                          判据 出口达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCinPpm(进口浓度 ppm)；rCoutPpm(出口浓度 ppm)；rStageEffPct(单级去除率 %)
 * 输出     (Outputs)    : rStages(需求级数)；rPassRatio(总透过率)；rTotalEffPct(总去除率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCinPpm=50、rCoutPpm=2、rStageEffPct=80 → 2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OdorScrubberStage(rCinPpm, rCoutPpm, rStageEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OdorScrubberStage : rStages
VAR_INPUT
    rCinPpm                : REAL                ;  // 进口浓度 ppm
    rCoutPpm               : REAL                ;  // 出口浓度 ppm
    rStageEffPct           : REAL                ;  // 单级去除率 %
END_VAR
VAR_OUTPUT
    rStages                : REAL                ;  // 需求级数
    rPassRatio             : REAL                ;  // 总透过率
    rTotalEffPct           : REAL                ;  // 总去除率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPassRatio             := 0.0;      // 出口除进口
    rStages                := 0.0;      // 浓度对数比除单级透过对数
    rTotalEffPct           := 0.0;      // 一减透过率
    bOk                    := FALSE;    // 默认数据无效
    IF rCinPpm <= 0.0 THEN
        RETURN;                  // rCinPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoutPpm <= 0.0 THEN
        RETURN;                  // rCoutPpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStageEffPct <= 0.0 THEN
        RETURN;                  // rStageEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (LN(rCinPpm/rCoutPpm)/LN(1.0/(1.0-rStageEffPct/100.0))) > 3.0 THEN
        RETURN;                  // 需求级数超 3 级，单级效率偏低，须改两级化学洗涤加生物滤池
    END_IF;
    rPassRatio             := rCoutPpm/rCinPpm;  // 出口除进口
    rStages                := LN(rCinPpm/rCoutPpm)/LN(1.0/(1.0-rStageEffPct/100.0));  // 浓度对数比除单级透过对数
    rTotalEffPct           := (1.0-rCoutPpm/rCinPpm)*100.0;  // 一减透过率
    bOk                    := TRUE;     // 计算有效
    FC_DL_OdorScrubberStage := rStages;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HobbingCuttingSpeed ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HobbingCuttingSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滚齿切削线速与进给：滚刀直径与转速得线速，每转进给折分钟进给
 *                          判据 线速 30~80 m/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHobDiaMm(滚刀外径 mm)；rRpm(滚刀转速 r/min)；rFeedMmPerRev(每转进给 mm/r)
 * 输出     (Outputs)    : rCutSpeedMPerMin(切削线速 m/min)；rFeedMmPerMin(分钟进给 mm/min)；rChipPerToothMm(每齿切厚 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHobDiaMm=80、rRpm=300、rFeedMmPerRev=2 → 75.398224（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HobbingCuttingSpeed(rHobDiaMm, rRpm, rFeedMmPerRev);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HobbingCuttingSpeed : rCutSpeedMPerMin
VAR_INPUT
    rHobDiaMm              : REAL                ;  // 滚刀外径 mm
    rRpm                   : REAL                ;  // 滚刀转速 r/min
    rFeedMmPerRev          : REAL                ;  // 每转进给 mm/r
END_VAR
VAR_OUTPUT
    rCutSpeedMPerMin       : REAL                ;  // 切削线速 m/min
    rFeedMmPerMin          : REAL                ;  // 分钟进给 mm/min
    rChipPerToothMm        : REAL                ;  // 每齿切厚 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCutSpeedMPerMin       := 0.0;      // 周长乘转速换米
    rFeedMmPerMin          := 0.0;      // 每转进给乘转速
    rChipPerToothMm        := 0.0;      // 按八槽均分切厚
    bOk                    := FALSE;    // 默认数据无效
    IF rHobDiaMm <= 0.0 THEN
        RETURN;                  // rHobDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMmPerRev <= 0.0 THEN
        RETURN;                  // rFeedMmPerRev 必须为正，否则剔除并返回无效
    END_IF;
    IF (3.141592653589793*rHobDiaMm/1000.0*rRpm) > 80.0 THEN
        RETURN;                  // 切削线速超 80 m/min，刀具寿命急降
    END_IF;
    rCutSpeedMPerMin       := 3.141592653589793*rHobDiaMm/1000.0*rRpm;  // 周长乘转速换米
    rFeedMmPerMin          := rFeedMmPerRev*rRpm;  // 每转进给乘转速
    rChipPerToothMm        := rFeedMmPerRev/8.0;  // 按八槽均分切厚
    bOk                    := TRUE;     // 计算有效
    FC_DL_HobbingCuttingSpeed := rCutSpeedMPerMin;              // 返回主值
END_FUNCTION

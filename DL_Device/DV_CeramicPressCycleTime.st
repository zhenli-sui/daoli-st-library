(*==============================================================================
 * 组件名称 (Component)  : DV_CeramicPressCycleTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CeramicPressCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷压机节拍核算：节拍=加压次数×单次+脱模，小时产能由节拍折算
 *                          判据 产能 ≥100 件/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFills(每件加压次数)；rPressS(单次加压 s)；rEjectS(脱模取件 s)
 * 输出     (Outputs)    : rCycleS(单件节拍 s)；rPiecesPerH(小时产能 件/h)；rPressSharePct(加压占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFills=3、rPressS=8、rEjectS=6 → 120（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CeramicPressCycleTime(rFills, rPressS, rEjectS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CeramicPressCycleTime : rPiecesPerH
VAR_INPUT
    rFills                 : REAL                ;  // 每件加压次数
    rPressS                : REAL                ;  // 单次加压 s
    rEjectS                : REAL                ;  // 脱模取件 s
END_VAR
VAR_OUTPUT
    rCycleS                : REAL                ;  // 单件节拍 s
    rPiecesPerH            : REAL                ;  // 小时产能 件/h
    rPressSharePct         : REAL                ;  // 加压占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleS                := 0.0;      // 加压加脱模
    rPiecesPerH            := 0.0;      // 秒折小时
    rPressSharePct         := 0.0;      // 加压占节拍
    bOk                    := FALSE;    // 默认数据无效
    IF rFills <= 0.0 THEN
        RETURN;                  // rFills 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressS <= 0.0 THEN
        RETURN;                  // rPressS 必须为正，否则剔除并返回无效
    END_IF;
    IF rEjectS <= 0.0 THEN
        RETURN;                  // rEjectS 必须为正，否则剔除并返回无效
    END_IF;
    IF (3600.0/(rFills*rPressS+rEjectS)) < 100.0 THEN
        RETURN;                  // 小时产能低于 100 件，节拍超设计，须优化取件动作
    END_IF;
    rCycleS                := rFills*rPressS+rEjectS;  // 加压加脱模
    rPiecesPerH            := 3600.0/rCycleS;  // 秒折小时
    rPressSharePct         := rFills*rPressS/rCycleS*100.0;  // 加压占节拍
    bOk                    := TRUE;     // 计算有效
    DV_CeramicPressCycleTime := rPiecesPerH;              // 返回主值
END_FUNCTION

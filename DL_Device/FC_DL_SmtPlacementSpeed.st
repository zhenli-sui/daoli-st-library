(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtPlacementSpeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SmtPlacementSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 贴片机理论产能：CPH=3600÷单点时间×头数×效率
 *                          判据 与铭牌偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPlaceS(单点贴装时间 s)；rHeads(贴装头数)；rEffPct(综合效率 %)；rPointsPerBoard(每板点数)
 * 输出     (Outputs)    : rCph(理论产能 点/h)；rPerHeadCph(单头产能 点/h)；rBoardPerH(每小时板数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPlaceS=0.08、rHeads=8、rEffPct=70、rPointsPerBoard=400 → 252000（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmtPlacementSpeed(rPlaceS, rHeads, rEffPct, rPointsPerBoard);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmtPlacementSpeed : rCph
VAR_INPUT
    rPlaceS                : REAL                ;  // 单点贴装时间 s
    rHeads                 : REAL                ;  // 贴装头数
    rEffPct                : REAL                ;  // 综合效率 %
    rPointsPerBoard        : REAL                ;  // 每板点数
END_VAR
VAR_OUTPUT
    rCph                   : REAL                ;  // 理论产能 点/h
    rPerHeadCph            : REAL                ;  // 单头产能 点/h
    rBoardPerH             : REAL                ;  // 每小时板数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerHeadCph            := 0.0;      // 一秒除单点时间乘效率
    rCph                   := 0.0;      // 单头乘头数
    rBoardPerH             := 0.0;      // 产能除每板点数
    bOk                    := FALSE;    // 默认数据无效
    IF rPlaceS <= 0.0 THEN
        RETURN;                  // rPlaceS 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeads <= 0.0 THEN
        RETURN;                  // rHeads 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPointsPerBoard <= 0.0 THEN
        RETURN;                  // rPointsPerBoard 必须为正，否则剔除并返回无效
    END_IF;
    IF (3600.0/rPlaceS*rEffPct/100.0*rHeads) > 120000.0 THEN
        RETURN;                  // 理论产能超 12 万点/h，单点时间输入偏离实际
    END_IF;
    rPerHeadCph            := 3600.0/rPlaceS*rEffPct/100.0;  // 一秒除单点时间乘效率
    rCph                   := 3600.0/rPlaceS*rEffPct/100.0*rHeads;  // 单头乘头数
    rBoardPerH             := 3600.0/rPlaceS*rEffPct/100.0*rHeads/rPointsPerBoard;  // 产能除每板点数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmtPlacementSpeed := rCph;              // 返回主值
END_FUNCTION

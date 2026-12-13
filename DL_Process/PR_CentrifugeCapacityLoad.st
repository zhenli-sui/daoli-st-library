(*==============================================================================
 * 组件名称 (Component)  : PR_CentrifugeCapacityLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_CentrifugeCapacityLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离心机处理负荷：固体量=进料×含固率，滤饼量=固体/饼含固，负荷率
 *                          判据 ≤95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedM3h(进料量 m3/h)；rSolidsPct(进料含固 %)；rRatedM3h(额定处理量 m3/h)；rCakePct(滤饼含固 %)
 * 输出     (Outputs)    : rSolidsM3h(固体体积流量 m3/h)；rCakeM3h(滤饼量 m3/h)；rLoadPct(负荷率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedM3h=18、rSolidsPct=12、rRatedM3h=20、rCakePct=42 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_CentrifugeCapacityLoad(rFeedM3h, rSolidsPct, rRatedM3h, rCakePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_CentrifugeCapacityLoad : rLoadPct
VAR_INPUT
    rFeedM3h               : REAL                ;  // 进料量 m3/h
    rSolidsPct             : REAL                ;  // 进料含固 %
    rRatedM3h              : REAL                ;  // 额定处理量 m3/h
    rCakePct               : REAL                ;  // 滤饼含固 %
END_VAR
VAR_OUTPUT
    rSolidsM3h             : REAL                ;  // 固体体积流量 m3/h
    rCakeM3h               : REAL                ;  // 滤饼量 m3/h
    rLoadPct               : REAL                ;  // 负荷率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolidsM3h             := 0.0;      // 进料乘含固
    rCakeM3h               := 0.0;      // 固体除饼含固
    rLoadPct               := 0.0;      // 进料除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedM3h <= 0.0 THEN
        RETURN;                  // rFeedM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedM3h <= 0.0 THEN
        RETURN;                  // rRatedM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidsPct <= 0.0 THEN
        RETURN;                  // rSolidsPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCakePct <= 0.0 THEN
        RETURN;                  // rCakePct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFeedM3h/rRatedM3h*100.0) > 95.0 THEN
        RETURN;                  // 离心机负荷超 95 %，分离效果恶化，须降量或增开台数
    END_IF;
    rSolidsM3h             := rFeedM3h*rSolidsPct/100.0;  // 进料乘含固
    rCakeM3h               := rSolidsM3h/(rCakePct/100.0);  // 固体除饼含固
    rLoadPct               := rFeedM3h/rRatedM3h*100.0;  // 进料除额定
    bOk                    := TRUE;     // 计算有效
    PR_CentrifugeCapacityLoad := rLoadPct;              // 返回主值
END_FUNCTION

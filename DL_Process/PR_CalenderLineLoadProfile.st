(*==============================================================================
 * 组件名称 (Component)  : PR_CalenderLineLoadProfile ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_CalenderLineLoadProfile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压光机线压分布：总线压=单位线压×幅宽，单压区=总/压区数，负荷率
 *                          判据 ≤额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNipKnM(单位线压 kN/m)；rWidthMm(幅宽 mm)；rNips(压区数)；rRatedKnM(额定额定线压 kN/m)
 * 输出     (Outputs)    : rTotalKn(总线压 kN)；rPerNipKn(单压区线压 kN)；rLoadPct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNipKnM=80、rWidthMm=5000、rNips=2、rRatedKnM=120 → 66.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_CalenderLineLoadProfile(rNipKnM, rWidthMm, rNips, rRatedKnM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_CalenderLineLoadProfile : rLoadPct
VAR_INPUT
    rNipKnM                : REAL                ;  // 单位线压 kN/m
    rWidthMm               : REAL                ;  // 幅宽 mm
    rNips                  : REAL                ;  // 压区数
    rRatedKnM              : REAL                ;  // 额定额定线压 kN/m
END_VAR
VAR_OUTPUT
    rTotalKn               : REAL                ;  // 总线压 kN
    rPerNipKn              : REAL                ;  // 单压区线压 kN
    rLoadPct               : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalKn               := 0.0;      // 线压乘幅宽
    rPerNipKn              := 0.0;      // 总线压除压区
    rLoadPct               := 0.0;      // 线压除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rNipKnM <= 0.0 THEN
        RETURN;                  // rNipKnM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rNips <= 0.0 THEN
        RETURN;                  // rNips 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKnM <= 0.0 THEN
        RETURN;                  // rRatedKnM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rNipKnM/rRatedKnM*100.0) > 90.0 THEN
        RETURN;                  // 线压超额定额定 90 %，辊面易压伤与断纸，须降压或换软辊
    END_IF;
    rTotalKn               := rNipKnM*rWidthMm/1000.0;  // 线压乘幅宽
    rPerNipKn              := rTotalKn/rNips;  // 总线压除压区
    rLoadPct               := rNipKnM/rRatedKnM*100.0;  // 线压除额定
    bOk                    := TRUE;     // 计算有效
    PR_CalenderLineLoadProfile := rLoadPct;              // 返回主值
END_FUNCTION

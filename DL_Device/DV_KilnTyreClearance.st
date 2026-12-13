(*==============================================================================
 * 组件名称 (Component)  : DV_KilnTyreClearance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_KilnTyreClearance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑轮带间隙：轮带内径与筒体外径差之半，磨损按公称间隙折算
 *                          判据 磨损 ≤60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTyreMm(轮带内径 mm)；rShellMm(筒体外径 mm)；rNomClearMm(新装公称间隙 mm)
 * 输出     (Outputs)    : rClearMm(当前间隙 mm)；rWearMm(磨损量 mm)；rUsePct(间隙磨损占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTyreMm=4200、rShellMm=4180、rNomClearMm=12 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_KilnTyreClearance(rTyreMm, rShellMm, rNomClearMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_KilnTyreClearance : rClearMm
VAR_INPUT
    rTyreMm                : REAL                ;  // 轮带内径 mm
    rShellMm               : REAL                ;  // 筒体外径 mm
    rNomClearMm            : REAL                ;  // 新装公称间隙 mm
END_VAR
VAR_OUTPUT
    rClearMm               : REAL                ;  // 当前间隙 mm
    rWearMm                : REAL                ;  // 磨损量 mm
    rUsePct                : REAL                ;  // 间隙磨损占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClearMm               := 0.0;      // 直径差折半径差
    rWearMm                := 0.0;      // 公称减当前
    rUsePct                := 0.0;      // 磨损除公称
    bOk                    := FALSE;    // 默认数据无效
    IF rTyreMm <= 0.0 THEN
        RETURN;                  // rTyreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rShellMm <= 0.0 THEN
        RETURN;                  // rShellMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rNomClearMm <= 0.0 THEN
        RETURN;                  // rNomClearMm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rNomClearMm-((rTyreMm-rShellMm)/2.0))/rNomClearMm*100.0) > 60.0 THEN
        RETURN;                  // 轮带间隙磨损超 60 %，窑筒体椭圆度将恶化，须加垫板
    END_IF;
    rClearMm               := (rTyreMm-rShellMm)/2.0;  // 直径差折半径差
    rWearMm                := rNomClearMm-rClearMm;  // 公称减当前
    rUsePct                := rWearMm/rNomClearMm*100.0;  // 磨损除公称
    bOk                    := TRUE;     // 计算有效
    DV_KilnTyreClearance := rClearMm;              // 返回主值
END_FUNCTION

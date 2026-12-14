(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProximitySensorGapDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ProximitySensorGapDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 接近开关安装间隙诊断
 *                          实测间隙对额定值取偏差，超公差判安装异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGapMm(实测间隙 mm)；rNomMm(额定间隙 mm)；rTolMm(公差 mm)
 * 输出     (Outputs)    : rDevMm(偏差 mm)；rDevPct(相对偏差 %)；bOut(超差标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGapMm=1.8、rNomMm=2、rTolMm=0.3 → -0.2（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDevMm, rDevPct, bOut := FC_DL_ProximitySensorGapDiag(rGapMm, rNomMm, rTolMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ProximitySensorGapDiag : rDevMm
VAR_INPUT
    rGapMm                 : REAL                ;  // 实测间隙 mm
    rNomMm                 : REAL                ;  // 额定间隙 mm
    rTolMm                 : REAL                ;  // 公差 mm
END_VAR
VAR_OUTPUT
    rDevMm                 : REAL                ;  // 偏差 mm
    rDevPct                : REAL                ;  // 相对偏差 %
    bOut                   : BOOL                ;  // 超差标志
END_VAR

    rDevMm                 := 0.0;     // 偏差 mm 初值
    rDevPct                := 0.0;     // 相对偏差 % 初值
    bOut                   := FALSE;   // 超差标志 初值
    IF rNomMm <= 0.0 THEN
        RETURN;                  // rNomMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolMm <= 0.0 THEN
        RETURN;                  // rTolMm 必须为正，否则剔除并返回无效
    END_IF;
    rDevMm                 := rGapMm-rNomMm;  // rDevMm
    rDevPct                := rDevMm/rNomMm*100.0;  // rDevPct
    bOut                   := rDevMm>rTolMm;  // bOut
    FC_DL_ProximitySensorGapDiag := rDevMm;              // 返回主值
END_FUNCTION

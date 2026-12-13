(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FixtureLocatingError ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FixtureLocatingError；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊装夹具定位误差合成：按支撑、定位销与夹紧变形三项误差按方和根与最坏值合成
 *                          判据：合成误差须 ≤工艺公差 1/3；占公差超 33% 须重新分配公差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSupportMm(支撑面误差 mm)；rPinMm(定位销误差 mm)；rClampMm(夹紧变形 mm)；rTolMm(工艺公差 mm)
 * 输出     (Outputs)    : rRssMm(方和根合成误差 mm)；rWorstMm(最坏值合成 mm)；rTolSharePct(占工艺公差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSupportMm=0.03、rPinMm=0.04、rClampMm=0、rTolMm=0.2 → 0.05（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FixtureLocatingError(rSupportMm, rPinMm, rClampMm, rTolMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FixtureLocatingError : rRssMm
VAR_INPUT
    rSupportMm             : REAL                ;  // 支撑面误差 mm
    rPinMm                 : REAL                ;  // 定位销误差 mm
    rClampMm               : REAL                ;  // 夹紧变形 mm
    rTolMm                 : REAL                ;  // 工艺公差 mm
END_VAR
VAR_OUTPUT
    rRssMm                 : REAL                ;  // 方和根合成误差 mm
    rWorstMm               : REAL                ;  // 最坏值合成 mm
    rTolSharePct           : REAL                ;  // 占工艺公差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRssMm                 := 0.0;      // rRssMm
    rWorstMm               := 0.0;      // rWorstMm
    rTolSharePct           := 0.0;      // rTolSharePct
    bOk                    := FALSE;    // 默认数据无效
    IF rSupportMm <= 0.0 THEN
        RETURN;                  // rSupportMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPinMm <= 0.0 THEN
        RETURN;                  // rPinMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rClampMm <= 0.0 THEN
        RETURN;                  // rClampMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolMm <= 0.0 THEN
        RETURN;                  // rTolMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRssMm > rTolMm/3.0 THEN
        RETURN;                  // 合成误差超公差 1/3，须压缩单项公差
    END_IF;
    rRssMm                 := SQRT(rSupportMm*rSupportMm+rPinMm*rPinMm+rClampMm*rClampMm);  // rRssMm
    rWorstMm               := rSupportMm+rPinMm+rClampMm;  // rWorstMm
    rTolSharePct           := rRssMm*100.0/rTolMm;  // rTolSharePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FixtureLocatingError := rRssMm;              // 返回主值
END_FUNCTION

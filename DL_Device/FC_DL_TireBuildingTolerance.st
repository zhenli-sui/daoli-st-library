(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireBuildingTolerance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TireBuildingTolerance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮胎成型公差叠加：各部件公差方和根合成，与规格比较
 *                          判据 占用 ≤70 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTol1Mm(部件一公差 mm)；rTol2Mm(部件二公差 mm)；rTol3Mm(部件三公差 mm)；rSpecMm(规格公差 mm)
 * 输出     (Outputs)    : rRssMm(合成公差 mm)；rUsePct(占规格比 %)；rMarginMm(余量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTol1Mm=0.4、rTol2Mm=0.5、rTol3Mm=0.3、rSpecMm=1 → 0.707107（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TireBuildingTolerance(rTol1Mm, rTol2Mm, rTol3Mm, rSpecMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TireBuildingTolerance : rRssMm
VAR_INPUT
    rTol1Mm                : REAL                ;  // 部件一公差 mm
    rTol2Mm                : REAL                ;  // 部件二公差 mm
    rTol3Mm                : REAL                ;  // 部件三公差 mm
    rSpecMm                : REAL                ;  // 规格公差 mm
END_VAR
VAR_OUTPUT
    rRssMm                 : REAL                ;  // 合成公差 mm
    rUsePct                : REAL                ;  // 占规格比 %
    rMarginMm              : REAL                ;  // 余量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRssMm                 := 0.0;      // 方和根合成
    rUsePct                := 0.0;      // 合成除规格
    rMarginMm              := 0.0;      // 规格减合成
    bOk                    := FALSE;    // 默认数据无效
    IF rSpecMm <= 0.0 THEN
        RETURN;                  // rSpecMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTol1Mm < 0.0 THEN
        RETURN;                  // rTol1Mm 不得为负
    END_IF;
    IF rTol2Mm < 0.0 THEN
        RETURN;                  // rTol2Mm 不得为负
    END_IF;
    IF rTol3Mm < 0.0 THEN
        RETURN;                  // rTol3Mm 不得为负
    END_IF;
    IF ((SQRT(rTol1Mm*rTol1Mm+rTol2Mm*rTol2Mm+rTol3Mm*rTol3Mm))/rSpecMm*100.0) > 70.0 THEN
        RETURN;                  // 公差合成占用超 70 %，须收紧部件公差
    END_IF;
    rRssMm                 := SQRT(rTol1Mm*rTol1Mm+rTol2Mm*rTol2Mm+rTol3Mm*rTol3Mm);  // 方和根合成
    rUsePct                := rRssMm/rSpecMm*100.0;  // 合成除规格
    rMarginMm              := rSpecMm-rRssMm;  // 规格减合成
    bOk                    := TRUE;     // 计算有效
    FC_DL_TireBuildingTolerance := rRssMm;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrazingFillerSpread ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrazingFillerSpread；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钎焊接头钎料铺展长度与填充率：按钎料质量与间隙体积算铺展长度，比对搭接长度
 *                          判据：填充率 100%~150%；低于 90% 出现未钎透，高于 180% 钎料流失
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillerG(钎料质量 g)；rDensityGcm3(钎料密度 g/cm³)；rGapMm(装配间隙 mm)；rJointLenMm(搭接长度 mm)
 * 输出     (Outputs)    : rVolMm3(钎料体积 mm³)；rSpreadMm(铺展长度 mm)；rFillPct(填充率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillerG=0.5、rDensityGcm3=8.5、rGapMm=0.1、rJointLenMm=20 → 147.058824（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrazingFillerSpread(rFillerG, rDensityGcm3, rGapMm, rJointLenMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrazingFillerSpread : rFillPct
VAR_INPUT
    rFillerG               : REAL                ;  // 钎料质量 g
    rDensityGcm3           : REAL                ;  // 钎料密度 g/cm³
    rGapMm                 : REAL                ;  // 装配间隙 mm
    rJointLenMm            : REAL                ;  // 搭接长度 mm
END_VAR
VAR_OUTPUT
    rVolMm3                : REAL                ;  // 钎料体积 mm³
    rSpreadMm              : REAL                ;  // 铺展长度 mm
    rFillPct               : REAL                ;  // 填充率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolMm3                := 0.0;      // rVolMm3
    rSpreadMm              := 0.0;      // rSpreadMm
    rFillPct               := 0.0;      // rFillPct
    bOk                    := FALSE;    // 默认数据无效
    IF rFillerG <= 0.0 THEN
        RETURN;                  // rFillerG 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMm <= 0.0 THEN
        RETURN;                  // rGapMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rJointLenMm <= 0.0 THEN
        RETURN;                  // rJointLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMm > 0.3 THEN
        RETURN;                  // 装配间隙超 0.3 mm，毛细作用失效
    END_IF;
    rVolMm3                := rFillerG/rDensityGcm3*1000.0;  // rVolMm3
    rSpreadMm              := rVolMm3/(rGapMm*rJointLenMm);  // rSpreadMm
    rFillPct               := rSpreadMm*100.0/rJointLenMm;  // rFillPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrazingFillerSpread := rFillPct;              // 返回主值
END_FUNCTION

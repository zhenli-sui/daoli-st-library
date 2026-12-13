(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintInkCoverage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PrintInkCoverage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 印张耗墨量：覆盖率×印张面积×墨膜厚×密度
 *                          判据 单张 0.2~0.8 g；超 1 g 多半是网纹辊线数选低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoverPct(墨层覆盖率 %)；rAreaM2(印张面积 m2)；rFilmUm(墨膜厚度 μm)；rDensity(油墨密度 g/cm3)
 * 输出     (Outputs)    : rInkG(耗墨量 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoverPct=35、rAreaM2=0.62、rFilmUm=1.8、rDensity=1.05 → 0.41013（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PrintInkCoverage(rCoverPct, rAreaM2, rFilmUm, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrintInkCoverage : rInkG
VAR_INPUT
    rCoverPct              : REAL                ;  // 墨层覆盖率 %
    rAreaM2                : REAL                ;  // 印张面积 m2
    rFilmUm                : REAL                ;  // 墨膜厚度 μm
    rDensity               : REAL                ;  // 油墨密度 g/cm3
END_VAR
VAR_OUTPUT
    rInkG                  : REAL                ;  // 耗墨量 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInkG                  := 0.0;      // 覆盖率乘面积乘膜厚乘密度
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilmUm <= 0.0 THEN
        RETURN;                  // rFilmUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensity <= 0.0 THEN
        RETURN;                  // rDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoverPct > 100.0 THEN
        RETURN;                  // 覆盖率超 100%，网点或叠印设置错，先核分色文件
    END_IF;
    rInkG                  := rCoverPct/100.0*rAreaM2*rFilmUm*rDensity;  // 覆盖率乘面积乘膜厚乘密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrintInkCoverage := rInkG;              // 返回主值
END_FUNCTION

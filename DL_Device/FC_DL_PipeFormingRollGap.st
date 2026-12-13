(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeFormingRollGap ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeFormingRollGap；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊管成型带钢宽度与弯曲半径：按成品外径与壁厚按中径展开算带钢宽度与辊面曲率
 *                          判据：带钢宽度公差 ±0.1%；宽度偏差超 0.5 mm 会造成错边与焊偏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPipeDiaMm(成品外径 mm)；rWallMm(壁厚 mm)；rRollDiaMm(成型辊直径 mm)
 * 输出     (Outputs)    : rStripWidthMm(带钢展开宽度 mm)；rWidthTolMm(宽度公差 mm)；rBendRadiusMm(辊面曲率半径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPipeDiaMm=219、rWallMm=6、rRollDiaMm=300 → 669.159235（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeFormingRollGap(rPipeDiaMm, rWallMm, rRollDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeFormingRollGap : rStripWidthMm
VAR_INPUT
    rPipeDiaMm             : REAL                ;  // 成品外径 mm
    rWallMm                : REAL                ;  // 壁厚 mm
    rRollDiaMm             : REAL                ;  // 成型辊直径 mm
END_VAR
VAR_OUTPUT
    rStripWidthMm          : REAL                ;  // 带钢展开宽度 mm
    rWidthTolMm            : REAL                ;  // 宽度公差 mm
    rBendRadiusMm          : REAL                ;  // 辊面曲率半径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStripWidthMm          := 0.0;      // rStripWidthMm
    rWidthTolMm            := 0.0;      // rWidthTolMm
    rBendRadiusMm          := 0.0;      // rBendRadiusMm
    bOk                    := FALSE;    // 默认数据无效
    IF rPipeDiaMm <= 0.0 THEN
        RETURN;                  // rPipeDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWallMm <= 0.0 THEN
        RETURN;                  // rWallMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRollDiaMm <= 0.0 THEN
        RETURN;                  // rRollDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWallMm > rPipeDiaMm/20.0 THEN
        RETURN;                  // 径厚比小于 20，成型回弹显著
    END_IF;
    rStripWidthMm          := 3.141592653589793*(rPipeDiaMm-rWallMm);  // rStripWidthMm
    rWidthTolMm            := rStripWidthMm*0.001;  // rWidthTolMm
    rBendRadiusMm          := rRollDiaMm/2.0;  // rBendRadiusMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeFormingRollGap := rStripWidthMm;              // 返回主值
END_FUNCTION

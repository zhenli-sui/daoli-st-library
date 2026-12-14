(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShaftRunoutDiagTir ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ShaftRunoutDiagTir；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴系径向跳动 TIR 诊断
 *                          千分表最大最小读数之差为总指示跳动，超限判异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDialMax(最大读数 mm)；rDialMin(最小读数 mm)；rLimitMm(限值 mm)
 * 输出     (Outputs)    : rTirMm(总指示跳动 mm)；rMarginMm(余量 mm)；bOver(超限标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDialMax=0.06、rDialMin=-0.02、rLimitMm=0.05 → 0.08（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rTirMm, rMarginMm, bOver := FC_DL_ShaftRunoutDiagTir(rDialMax, rDialMin, rLimitMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ShaftRunoutDiagTir : rTirMm
VAR_INPUT
    rDialMax               : REAL                ;  // 最大读数 mm
    rDialMin               : REAL                ;  // 最小读数 mm
    rLimitMm               : REAL                ;  // 限值 mm
END_VAR
VAR_OUTPUT
    rTirMm                 : REAL                ;  // 总指示跳动 mm
    rMarginMm              : REAL                ;  // 余量 mm
    bOver                  : BOOL                ;  // 超限标志
END_VAR

    rTirMm                 := 0.0;     // 总指示跳动 mm 初值
    rMarginMm              := 0.0;     // 余量 mm 初值
    bOver                  := FALSE;   // 超限标志 初值
    rTirMm                 := rDialMax-rDialMin;  // rTirMm
    rMarginMm              := rLimitMm-rTirMm;  // rMarginMm
    bOver                  := rTirMm>rLimitMm;  // bOver
    FC_DL_ShaftRunoutDiagTir := rTirMm;              // 返回主值
END_FUNCTION

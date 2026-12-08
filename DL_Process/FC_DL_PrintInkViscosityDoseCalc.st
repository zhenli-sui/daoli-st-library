(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintInkViscosityDoseCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   油墨粘度调节的溶剂添加量。
 *   按实测与目标秒数、墨槽体积与溶剂本身粘度反算需加溶剂量，
 *   带单次上限与过量保护，供自动加溶剂阀使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据混合粘度按体积分数的倒数线性近似（工程简化）与柔印/凹印粘度控制惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 粘度 10..200 s（涂-4 杯）；墨量 1..200 L；加量不超过墨量 15 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rViscMeasS        : REAL ｜ 实测粘度 s
// [IN] rViscTargetS      : REAL ｜ 目标粘度 s
// [IN] rInkVolL          : REAL ｜ 墨槽墨量 L
// [IN] rSolvViscS        : REAL ｜ 溶剂自身粘度 s
// [IN] rMaxAddL          : REAL ｜ 单次加量上限 L
// [OUT] bOk               : BOOL ｜ 参数合法
// [OUT] nDir              : INT ｜ 0 不动 1 加溶剂
// 计算口径 / formula: Vs=Vi*(Vm-Vt)/(Vm-Vs)；超 15 % 墨量截断
// 调用示例 / usage:
//   rAdd := FC_DL_PrintInkViscosityDoseCalc(28.0, 22.0, 40.0, 1.0, 5.0, bOk, nDir);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintInkViscosityDoseCalc : REAL
VAR_INPUT
        rViscMeasS   : REAL ;  // 实测粘度 s
        rViscTargetS : REAL ;  // 目标粘度 s
        rInkVolL     : REAL ;  // 墨槽墨量 L
        rSolvViscS   : REAL ;  // 溶剂粘度 s
        rMaxAddL     : REAL ;  // 单次上限 L

END_VAR
VAR_OUTPUT
        bOk          : BOOL ;  // 参数合法
        nDir         : INT  ;  // 0 不动 1 加溶剂

END_VAR
VAR
        rAdd     : REAL ;  // 计算加量 L
        rCapL    : REAL ;  // 墨量 15 % 截断值
END_VAR
        bOk := FALSE;
        nDir := 0;
        rAdd := 0.0;
        IF (rViscMeasS <= 0.0) OR (rViscTargetS <= 0.0) THEN
            FC_DL_PrintInkViscosityDoseCalc := 0.0;
            RETURN;
        END_IF;
        IF (rInkVolL <= 0.0) OR (rMaxAddL <= 0.0) THEN
            FC_DL_PrintInkViscosityDoseCalc := 0.0;
            RETURN;
        END_IF;
        (* 已达标或偏低时不再加溶剂（加溶剂只会更稀） *)
        IF rViscMeasS <= rViscTargetS + 0.2 THEN
            bOk := TRUE;
            FC_DL_PrintInkViscosityDoseCalc := 0.0;
            RETURN;
        END_IF;
        (* 分母为实测与溶剂粘度之差，必须显著大于零 *)
        IF (rViscMeasS - rSolvViscS) < 0.5 THEN
            FC_DL_PrintInkViscosityDoseCalc := 0.0;
            RETURN;
        END_IF;
        rAdd := rInkVolL * (rViscMeasS - rViscTargetS) / (rViscMeasS - rSolvViscS);
        rCapL := rInkVolL * 0.15;
        IF rAdd > rCapL THEN
            rAdd := rCapL;
        END_IF;
        IF rAdd > rMaxAddL THEN
            rAdd := rMaxAddL;
        END_IF;
        IF rAdd > 0.001 THEN
            nDir := 1;
        END_IF;
        bOk := TRUE;
        FC_DL_PrintInkViscosityDoseCalc := rAdd;
END_FUNCTION

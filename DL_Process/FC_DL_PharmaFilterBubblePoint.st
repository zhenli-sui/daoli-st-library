(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaFilterBubblePoint
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   除菌过滤器完整性判定：起泡点法与扩散流法两路判据，任一不满足即不合格，
 *   并给出归一化扩散流（sccm/cm²）以便不同规格滤芯横向比较。
 *   扩散流必须按膜面积归一化：不归一化时大滤芯的绝对扩散流天然更大，用同一门限
 *   会把合格的大滤芯全判成漏；归一化后门限才与滤芯尺寸无关。
 *   两种方法不是二选一：起泡点反映最大孔径，扩散流反映整体孔隙完整性，单看一项
 *   会漏掉"孔径合格但局部缺陷"的滤芯。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASTM F316-03(2019)（起泡点与孔径测定）、PDA TR 26（除菌过滤验证）、
 *                         GMP 附录 1 第 6 章 无菌工艺（过滤器完整性测试）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 压力 mbar（表压）；扩散流 sccm；面积 cm²；判据门限与方向由调用方按滤芯规格给出
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rBpMeasured 实测起泡点 [mbar]
//   rBpLimit    起泡点下限 [mbar]（低于此值判漏）
//   rDiffFlow   实测扩散流 [sccm]（测试压力下）
//   rDiffLimit  归一化扩散流上限 [sccm/cm²]，典型 0.5~1.0
//   rArea       有效过滤面积 [cm²]
// 计算口径 / formula:
//   归一化扩散流 = rDiffFlow / rArea
//   bBpOk = rBpMeasured >= rBpLimit；bDiffOk = 归一化值 <= rDiffLimit
//   bPass = bBpOk AND bDiffOk（两项都要，不取或）
// 调用示例 / usage:
//   bOk := FC_DL_PharmaFilterBubblePoint(rBpMeasured := 3450.0, rBpLimit := 3200.0,
//           rDiffFlow := 8.5, rDiffLimit := 0.6, rArea := 20.0,
//           bPass => bP, rNormFlow => rNF, nFailCode => nF);
// 扫描周期 / 每次完整性测试一次（批前/批后）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaFilterBubblePoint : BOOL
VAR_INPUT
    rBpMeasured : REAL;
    rBpLimit    : REAL;
    rDiffFlow   : REAL;
    rDiffLimit  : REAL;
    rArea       : REAL;
END_VAR
VAR_OUTPUT
    rNormFlow : REAL;
    bBpOk     : BOOL;
    bDiffOk   : BOOL;
    bPass     : BOOL;
    nFailCode : INT;   // 0=合格 1=起泡点不足 2=扩散流超限 3=两项均不合格 4=参数无效
    bValid    : BOOL;
END_VAR

rNormFlow := 0.0;
bBpOk := FALSE;
bDiffOk := FALSE;
bPass := FALSE;
nFailCode := 4;
bValid := FALSE;

IF (rArea > 0.0) AND (rDiffLimit > 0.0) THEN
    // 段 1｜按面积归一化（不归一化则大滤芯恒超标）
    rNormFlow := rDiffFlow / rArea;

    // 段 2｜两路判据独立求值
    bBpOk := (rBpMeasured >= rBpLimit);
    bDiffOk := (rNormFlow <= rDiffLimit);
    bPass := bBpOk AND bDiffOk;

    // 段 3｜失败原因分别给出，两项都错时报 3 便于区分"整支失效"与"局部缺陷"
    IF bPass THEN
        nFailCode := 0;
    ELSIF (NOT bBpOk) AND (NOT bDiffOk) THEN
        nFailCode := 3;
    ELSIF NOT bBpOk THEN
        nFailCode := 1;
    ELSE
        nFailCode := 2;
    END_IF;
    bValid := TRUE;
END_IF;

FC_DL_PharmaFilterBubblePoint := bPass;
END_FUNCTION

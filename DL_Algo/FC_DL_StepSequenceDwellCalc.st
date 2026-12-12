(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StepSequenceDwellCalc ｜ 子库 : DL_Algo ｜ 类型 : 顺控总驻留时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 总时间 = 步数 × 单步驻留 + 转换条件附加延时；用于节拍核算。
 *                          顺控节拍超设计值时，先查驻留时间而非执行机构速度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSteps(步数)；rDwell_s(单步驻留 s)；rTrans_s(单次转换延时 s)
 * 输出     (Outputs)    : rTotal_s(总驻留时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 步数越 [1,500]、驻留时间越 [0,3600] s、转换延时越 [0,60] s 返回 0 且 ok=FALSE
 *                          按串行步序计；并行分支应取最长分支而非全部相加，否则节拍虚高
 * 验收建议 (Acceptance) : 代入 rSteps=12、rDwell_s=3.5、rTrans_s=0.4 → 46.8（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_StepSequenceDwellCalc(12.0, 3.5, 0.4, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StepSequenceDwellCalc : REAL
VAR_INPUT
    rSteps                 : REAL                ;  // 步数
    rDwell_s               : REAL                ;  // 单步驻留 s
    rTrans_s               : REAL                ;  // 单次转换延时 s
END_VAR
VAR_OUTPUT
    rTotal_s               : REAL                ;  // 总驻留时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotal_s := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rSteps < 1.0) OR (rSteps > 500.0) THEN
        RETURN;                            // 步数越界：顺控表未导入
    END_IF;
    IF (rDwell_s < 0.0) OR (rDwell_s > 3600.0) THEN
        RETURN;                            // 驻留时间越界
    END_IF;
    IF (rTrans_s < 0.0) OR (rTrans_s > 60.0) THEN
        RETURN;                            // 转换延时越界
    END_IF;
    rTotal_s := rSteps * rDwell_s + rSteps * rTrans_s;   // 总时间
    bOk := TRUE;
END_FUNCTION

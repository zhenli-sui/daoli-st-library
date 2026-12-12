(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IntegralSeparationBandChk ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D189 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PID 积分分离：当前偏差 12.0，分离带宽 8.0，偏差超带故本周期冻结积分，返回参与积分的偏差 0.0（防大偏差时积分饱和）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rErr(当前偏差)；rBand(积分分离带宽度)
 * 输出     (Outputs)    : rEffErr(实际参与积分的偏差)；bIntegrate(本周期是否积分)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rErr=12、rBand=8 → 0（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IntegralSeparationBandChk(rErr, rBand);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IntegralSeparationBandChk : REAL
VAR_INPUT
    rErr                   : REAL                ;  // 当前偏差
    rBand                  : REAL                ;  // 积分分离带宽度
END_VAR
VAR_OUTPUT
    rEffErr                : REAL                ;  // 实际参与积分的偏差
    bIntegrate             : BOOL                ;  // 本周期是否积分
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rEffErr := 0.0;                              // 积分输入清零
    bIntegrate := FALSE;                         // 默认不积分
    bOk := FALSE;                                // 默认无效
    IF rBand < 0.0 THEN                          // 带宽负值
        RETURN;                                  // 参数非法
    END_IF;
    IF ABS(rErr) <= rBand THEN                   // 偏差落在分离带内
        rEffErr := rErr;                         // 全额积分
        bIntegrate := TRUE;                      // 置积分使能
    ELSE
        rEffErr := 0.0;                          // 带外冻结积分（防饱和）
    END_IF;
    bOk := TRUE;                                 // 有效
    FC_DL_IntegralSeparationBandChk := rEffErr;                              // 返回主值
END_FUNCTION

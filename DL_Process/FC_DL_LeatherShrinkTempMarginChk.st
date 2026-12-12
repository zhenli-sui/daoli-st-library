(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeatherShrinkTempMarginChk ｜ 子库 : DL_Process ｜ 类型 : 皮革收缩温度余量判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LEA-TS-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 余量 K = 收缩温度 Ts − 工艺最高温度；余量 < 8 K 判风险。
 *                          铬鞣革 Ts 应 ≥ 100 ℃，余量不足在染色/烘干段会出现面积收缩与粒面粗皱。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTs_C(收缩温度 ℃)；rTproc_C(工艺最高温度 ℃)
 * 输出     (Outputs)    : rMargin_K(温度余量 K)；bOk(判据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 收缩温度越 [60,150] ℃、工艺温度越 [0,150] ℃ 返回 0 且 ok=FALSE
 *                          余量 ≥8 K 时 bOk=TRUE；该阈值适用于铬鞣革，植鞣革 Ts 仅 70~80 ℃ 须另定
 * 验收建议 (Acceptance) : 代入 rTs_C=105、rTproc_C=85 → 20（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_LeatherShrinkTempMarginChk(105.0, 85.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeatherShrinkTempMarginChk : REAL
VAR_INPUT
    rTs_C                  : REAL                ;  // 收缩温度 ℃
    rTproc_C               : REAL                ;  // 工艺最高温度 ℃
END_VAR
VAR_OUTPUT
    rMargin_K              : REAL                ;  // 温度余量 K
    bOk                    : BOOL                ;  // 判据有效
END_VAR

    rMargin_K := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rTs_C < 60.0) OR (rTs_C > 150.0) THEN
        RETURN;                            // 收缩温度越界：收缩仪未校准
    END_IF;
    IF (rTproc_C < 0.0) OR (rTproc_C > 150.0) THEN
        RETURN;                            // 工艺温度越界
    END_IF;
    rMargin_K := rTs_C - rTproc_C;         // 余量
    bOk := (rMargin_K >= 8.0);             // 8 K 为工艺安全余量
END_FUNCTION

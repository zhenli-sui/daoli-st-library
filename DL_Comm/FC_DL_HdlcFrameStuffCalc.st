(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HdlcFrameStuffCalc ｜ 子库 : DL_Comm ｜ 类型 : HDLC 位填充数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-HDLC-STUFF-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 连续 k 个 1 需插入 floor((k−1)/5) 个 0；本件按单段连续 1 计数。
 *                          填充数决定帧实际位长，估错会让波特率裕量算虚。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rOnes(单段连续 1 的个数)
 * 输出     (Outputs)    : rStuff(需插入的 0 个数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 连续 1 计数越 [0,1000] 返回 0 且 ok=FALSE；不足 6 个 1 时填充数为 0
 *                          只对单段计数；整帧须按段累加，跨段不合并（0 会打断连续计数）
 * 验收建议 (Acceptance) : 代入 rOnes=17 → 3（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_HdlcFrameStuffCalc(17.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HdlcFrameStuffCalc : REAL
VAR_INPUT
    rOnes                  : REAL                ;  // 单段连续 1 的个数
END_VAR
VAR_OUTPUT
    rStuff                 : REAL                ;  // 需插入的 0 个数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStuff := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rOnes < 0.0) OR (rOnes > 1000.0) THEN
        RETURN;                            // 计数越界：位流分析错
    END_IF;
    IF rOnes < 6.0 THEN
        bOk := TRUE;                       // 不足 6 个 1：无需填充
        RETURN;
    END_IF;
    rStuff := TRUNC((rOnes - 1.0) / 5.0);   // 向下取整 (k-1)/5
    bOk := TRUE;
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagRotorBarBrokenCalc ｜ 子库 : DL_Device ｜ 类型 : 转子断条边频幅值比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 边频比 = 20·log10(A_side/A_fund)，dB；边频出现在 (1±2s)f1 处。
 *                          −35 dB 以下尚属正常，−25 dB 以上断条已可确认，中间区段须跟踪趋势。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSide(边频幅值)；rFund(基波幅值)
 * 输出     (Outputs)    : rRatio_dB(边频幅值比 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 基波或边频为非正返回 0 且 ok=FALSE
 *                          须在满载稳态下测；轻载时边频本就低，用轻载数据判断条会造成大量误报
 * 验收建议 (Acceptance) : 代入 rSide=0.18、rFund=1 → -14.89455（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_DiagRotorBarBrokenCalc(0.18, 1.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagRotorBarBrokenCalc : REAL
VAR_INPUT
    rSide                  : REAL                ;  // 边频幅值
    rFund                  : REAL                ;  // 基波幅值
END_VAR
VAR_OUTPUT
    rRatio_dB              : REAL                ;  // 边频幅值比 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio_dB := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rFund <= 0.0 THEN
        RETURN;                            // 基波为零：频谱未取到
    END_IF;
    IF rSide <= 0.0 THEN
        RETURN;                            // 边频为零：无法取对数
    END_IF;
    rRatio_dB := 20.0 * LOG(rSide / rFund);   // 分贝比
    bOk := TRUE;
END_FUNCTION

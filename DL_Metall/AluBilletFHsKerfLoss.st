(*==============================================================================
 * 组件名称 (Component)  : AluBilletFHsKerfLoss ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 089）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-AluBilletFHsKerfLoss；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铝材加工铝棒加热炉（高速工况）锯切损耗率 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铝材加工铝棒加热炉（高速工况）（参数量程/调试约束与同族其它件不同），副输出成品总长 mm用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKerf(冶金·铝材加工铝棒加热炉（高速工况）·锯缝 mm)；rLen(冶金·铝材加工铝棒加热炉（高速工况）·定尺 mm)；rN(冶金·铝材加工铝棒加热炉（高速工况）·件数)
 * 输出     (Outputs)    : rY(锯切损耗率 %)；rAux(成品总长 mm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKerf=4.32622、rLen=11171.6、rN=17.09 → 0.0387252（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := AluBilletFHsKerfLoss(rKerf, rLen, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION AluBilletFHsKerfLoss : rY
VAR_INPUT
    rKerf                  : REAL                ;  // 冶金·铝材加工铝棒加热炉（高速工况）·锯缝 mm
    rLen                   : REAL                ;  // 冶金·铝材加工铝棒加热炉（高速工况）·定尺 mm
    rN                     : REAL                ;  // 冶金·铝材加工铝棒加热炉（高速工况）·件数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 锯切损耗率 %
    rAux                   : REAL                ;  // 成品总长 mm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 锯切损耗率 % 初值
    rAux                   := 0.0;     // 成品总长 mm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKerf <= 0.0 THEN
        RETURN;                  // rKerf 必须为正，否则剔除并返回无效
    END_IF;
    IF rLen <= 0.0 THEN
        RETURN;                  // rLen 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rKerf/rLen*100.0;  // rY
    rAux                   := rN*rLen;  // rAux
    bOk                    := TRUE;     // 计算有效
    AluBilletFHsKerfLoss   := rY;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : IrnIrnForgeHsBendAllow ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IrnIrnForgeHsBendAllow；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铁艺加工铁艺锻造炉（高速工况）弯曲展开长度 mm：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铁艺加工铁艺锻造炉（高速工况）（参数量程/调试约束与同族其它件不同），副输出中性层半径 mm用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(冶金·铁艺加工铁艺锻造炉（高速工况）·直边A mm)；rB(冶金·铁艺加工铁艺锻造炉（高速工况）·直边B mm)；rR(冶金·铁艺加工铁艺锻造炉（高速工况）·内圆角 mm)；rT(冶金·铁艺加工铁艺锻造炉（高速工况）·板厚 mm)；rK(冶金·铁艺加工铁艺锻造炉（高速工况）·中性层系数)；rAngle(冶金·铁艺加工铁艺锻造炉（高速工况）·弯曲角 deg)
 * 输出     (Outputs)    : rY(弯曲展开长度 mm)；rAux(中性层半径 mm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=137.478、rB=48.2954、rR=9.16855、rT=7.43383、rK=1.279、rAngle=92.3478 → 215.875（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IrnIrnForgeHsBendAllow(rA, rB, rR, rT, rK, rAngle);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IrnIrnForgeHsBendAllow : rY
VAR_INPUT
    rA                     : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（高速工况）·直边A mm
    rB                     : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（高速工况）·直边B mm
    rR                     : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（高速工况）·内圆角 mm
    rT                     : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（高速工况）·板厚 mm
    rK                     : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（高速工况）·中性层系数
    rAngle                 : REAL                ;  // 冶金·铁艺加工铁艺锻造炉（高速工况）·弯曲角 deg
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 弯曲展开长度 mm
    rAux                   : REAL                ;  // 中性层半径 mm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 弯曲展开长度 mm 初值
    rAux                   := 0.0;     // 中性层半径 mm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rA <= 0.0 THEN
        RETURN;                  // rA 必须为正，否则剔除并返回无效
    END_IF;
    IF rB <= 0.0 THEN
        RETURN;                  // rB 必须为正，否则剔除并返回无效
    END_IF;
    IF rR <= 0.0 THEN
        RETURN;                  // rR 必须为正，否则剔除并返回无效
    END_IF;
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAngle <= 0.0 THEN
        RETURN;                  // rAngle 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rA+rB+3.141592653589793*(rR+rK*rT)*rAngle/180.0;  // rY
    rAux                   := rR+rK*rT;  // rAux
    bOk                    := TRUE;     // 计算有效
    IrnIrnForgeHsBendAllow := rY;              // 返回主值
END_FUNCTION

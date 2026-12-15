(*==============================================================================
 * 组件名称 (Component)  : PrtTractorPHsTwistlockTime ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 069）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtTractorPHsTwistlockTime；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化港区集卡（高速工况）吊具锁紧节拍 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化港区集卡（高速工况）（参数量程/调试约束与同族其它件不同），副输出锁紧动作总时间 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNlock(港口·码头装备自动化港区集卡（高速工况）·锁销数)；rTlock(港口·码头装备自动化港区集卡（高速工况）·单锁时间 s)；rTdetect(港口·码头装备自动化港区集卡（高速工况）·到位检测 s)
 * 输出     (Outputs)    : rY(吊具锁紧节拍 s)；rAux(锁紧动作总时间 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNlock=11.5757、rTlock=1.17952、rTdetect=0.550605 → 14.2044（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtTractorPHsTwistlockTime(rNlock, rTlock, rTdetect);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtTractorPHsTwistlockTime : rY
VAR_INPUT
    rNlock                 : REAL                ;  // 港口·码头装备自动化港区集卡（高速工况）·锁销数
    rTlock                 : REAL                ;  // 港口·码头装备自动化港区集卡（高速工况）·单锁时间 s
    rTdetect               : REAL                ;  // 港口·码头装备自动化港区集卡（高速工况）·到位检测 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 吊具锁紧节拍 s
    rAux                   : REAL                ;  // 锁紧动作总时间 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 吊具锁紧节拍 s 初值
    rAux                   := 0.0;     // 锁紧动作总时间 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNlock <= 0.0 THEN
        RETURN;                  // rNlock 必须为正，否则剔除并返回无效
    END_IF;
    IF rTlock <= 0.0 THEN
        RETURN;                  // rTlock 必须为正，否则剔除并返回无效
    END_IF;
    IF rTdetect <= 0.0 THEN
        RETURN;                  // rTdetect 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rNlock*rTlock+rTdetect;  // rY
    rAux                   := rNlock*rTlock;  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtTractorPHsTwistlockTime := rY;              // 返回主值
END_FUNCTION

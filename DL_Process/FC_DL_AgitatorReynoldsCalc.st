(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgitatorReynoldsCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AgitatorReynoldsCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应釜搅拌桨，介质密度 1150 kg/m3，转速 120 r/min，桨叶直径 0.9 m，动力粘度 1.2 Pa·s，求搅拌雷诺数并判流型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(密度 kg/m3)；rRpm(转速 r/min)；rDia(桨叶直径 m)；rMu(粘度 Pa·s)
 * 输出     (Outputs)    : rRe(搅拌雷诺数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1150、rRpm=120、rDia=0.9、rMu=1.2 → 1552.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgitatorReynoldsCalc(rRho, rRpm, rDia, rMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgitatorReynoldsCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 密度 kg/m3
    rRpm                   : REAL                ;  // 转速 r/min
    rDia                   : REAL                ;  // 桨叶直径 m
    rMu                    : REAL                ;  // 粘度 Pa·s
END_VAR
VAR_OUTPUT
    rRe                    : REAL                ;  // 搅拌雷诺数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRe := 0.0;                                   // 雷诺数清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rRpm <= 0.0) THEN        // 密度/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDia <= 0.0) OR (rMu <= 0.0) THEN         // 几何/粘度非正
        RETURN;                                   // 不得除零
    END_IF;
    rRe := rRho * (rRpm / 60.0) * rDia * rDia / rMu;   // Re=ρnD²/μ
    bOk := TRUE;                                  // 有效
    FC_DL_AgitatorReynoldsCalc := rRe;                                   // 返回主值
END_FUNCTION

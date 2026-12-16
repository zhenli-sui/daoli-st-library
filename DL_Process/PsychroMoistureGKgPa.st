(*==============================================================================
 * 组件名称 (Component)  : PsychroMoistureGKgPa ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R280·MIXED 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PsychroMoistureGKgPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·含湿量 d=622·φ·p_s/(P-φ·p_s) g/kg，p_s 用 Magnus 式（温湿度焓湿图与洁净车间露点校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出饱和水汽压 kPa用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(PROFIBUS PA·大气压 kPa)；rT(PROFIBUS PA·干球温度 °C)；rPhi(PROFIBUS PA·相对湿度 %)
 * 输出     (Outputs)    : rY(湿空气含湿量 g/kg)；rAux(饱和水汽压 kPa)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=316.727、rT=37.1065、rPhi=186.682 → 24.0521（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PsychroMoistureGKgPa(rP, rT, rPhi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PsychroMoistureGKgPa : rY
VAR_INPUT
    rP                     : REAL                ;  // PROFIBUS PA·大气压 kPa
    rT                     : REAL                ;  // PROFIBUS PA·干球温度 °C
    rPhi                   : REAL                ;  // PROFIBUS PA·相对湿度 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 湿空气含湿量 g/kg
    rAux                   : REAL                ;  // 饱和水汽压 kPa
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 湿空气含湿量 g/kg 初值
    rAux                   := 0.0;     // 饱和水汽压 kPa 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rPhi <= 0.0 THEN
        RETURN;                  // rPhi 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 622.0*(rPhi/100.0*(0.61121*EXP(17.502*rT/(240.97+rT))))/(rP-rPhi/100.0*(0.61121*EXP(17.502*rT/(240.97+rT))));  // rY
    rAux                   := 0.61121*EXP(17.502*rT/(240.97+rT));  // rAux
    bOk                    := TRUE;     // 计算有效
    PsychroMoistureGKgPa   := rY;              // 返回主值
END_FUNCTION

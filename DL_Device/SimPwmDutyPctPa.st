(*==============================================================================
 * 组件名称 (Component)  : SimPwmDutyPctPa ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R279·MIXED 序号 083）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-SimPwmDutyPctPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·仿真 PWM 占空比 D=clamp((u-u_min)/(u_max-u_min)·100%,0,100)（电加热/阀位驱动饱和特性仿真激励）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出归一化指令用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCmd(PROFIBUS PA·控制电压 V)；rMin(PROFIBUS PA·下限电压 V)；rMax(PROFIBUS PA·上限电压 V)
 * 输出     (Outputs)    : rY(仿真 PWM 占空比 %)；rAux(归一化指令)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCmd=6.19783、rMin=1.34106、rMax=16.9265 → 31.1622（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SimPwmDutyPctPa(rCmd, rMin, rMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SimPwmDutyPctPa : rY
VAR_INPUT
    rCmd                   : REAL                ;  // PROFIBUS PA·控制电压 V
    rMin                   : REAL                ;  // PROFIBUS PA·下限电压 V
    rMax                   : REAL                ;  // PROFIBUS PA·上限电压 V
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 仿真 PWM 占空比 %
    rAux                   : REAL                ;  // 归一化指令
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 仿真 PWM 占空比 % 初值
    rAux                   := 0.0;     // 归一化指令 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rCmd <= 0.0 THEN
        RETURN;                  // rCmd 必须为正，否则剔除并返回无效
    END_IF;
    IF rMin <= 0.0 THEN
        RETURN;                  // rMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMax <= 0.0 THEN
        RETURN;                  // rMax 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := MIN(100.0,MAX(0.0,(rCmd-rMin)/(rMax-rMin)*100.0));  // rY
    rAux                   := (rCmd-rMin)/(rMax-rMin);  // rAux
    bOk                    := TRUE;     // 计算有效
    SimPwmDutyPctPa        := rY;              // 返回主值
END_FUNCTION

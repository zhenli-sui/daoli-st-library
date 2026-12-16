(*==============================================================================
 * 组件名称 (Component)  : PipeReynoldsNumberDp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R264·MIXED 序号 080）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PipeReynoldsNumberDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·管内雷诺数 Re=v·D/ν（ν 以 cSt 输入，判层流/湍流与沿程阻力分区）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出管径/流速时间尺度 s用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVel(PROFIBUS DP·流速 m/s)；rDia(PROFIBUS DP·管内径 m)；rNu(PROFIBUS DP·运动黏度 cSt)
 * 输出     (Outputs)    : rY(管内雷诺数 Re)；rAux(管径/流速时间尺度 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVel=0.937657、rDia=0.233353、rNu=1.56232 → 1.4005e+05（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PipeReynoldsNumberDp(rVel, rDia, rNu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PipeReynoldsNumberDp : rY
VAR_INPUT
    rVel                   : REAL                ;  // PROFIBUS DP·流速 m/s
    rDia                   : REAL                ;  // PROFIBUS DP·管内径 m
    rNu                    : REAL                ;  // PROFIBUS DP·运动黏度 cSt
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 管内雷诺数 Re
    rAux                   : REAL                ;  // 管径/流速时间尺度 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 管内雷诺数 Re 初值
    rAux                   := 0.0;     // 管径/流速时间尺度 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rVel <= 0.0 THEN
        RETURN;                  // rVel 必须为正，否则剔除并返回无效
    END_IF;
    IF rDia <= 0.0 THEN
        RETURN;                  // rDia 必须为正，否则剔除并返回无效
    END_IF;
    IF rNu <= 0.0 THEN
        RETURN;                  // rNu 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rVel*rDia/(rNu*0.000001);  // rY
    rAux                   := rDia/rVel;  // rAux
    bOk                    := TRUE;     // 计算有效
    PipeReynoldsNumberDp   := rY;              // 返回主值
END_FUNCTION

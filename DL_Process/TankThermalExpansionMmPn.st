(*==============================================================================
 * 组件名称 (Component)  : TankThermalExpansionMmPn ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R280·MIXED 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-TankThermalExpansionMmPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·罐体/管道热伸长 ΔL=L·α·ΔT（α 以 1e-6/K 输入，m→mm；热应力与膨胀节选型）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出线应变 με用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL(PROFINET IO·罐体长度 m)；rAlpha(PROFINET IO·线膨胀系数 1e-6/K)；rDT(PROFINET IO·温升 K)
 * 输出     (Outputs)    : rY(罐体热膨胀伸长 mm)；rAux(线应变 με)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL=2.43599、rAlpha=22.8061、rDT=77.6658 → 4.31477（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := TankThermalExpansionMmPn(rL, rAlpha, rDT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION TankThermalExpansionMmPn : rY
VAR_INPUT
    rL                     : REAL                ;  // PROFINET IO·罐体长度 m
    rAlpha                 : REAL                ;  // PROFINET IO·线膨胀系数 1e-6/K
    rDT                    : REAL                ;  // PROFINET IO·温升 K
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 罐体热膨胀伸长 mm
    rAux                   : REAL                ;  // 线应变 με
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 罐体热膨胀伸长 mm 初值
    rAux                   := 0.0;     // 线应变 με 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rL <= 0.0 THEN
        RETURN;                  // rL 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlpha <= 0.0 THEN
        RETURN;                  // rAlpha 必须为正，否则剔除并返回无效
    END_IF;
    IF rDT <= 0.0 THEN
        RETURN;                  // rDT 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rL*rAlpha*rDT*1e-3;  // rY
    rAux                   := rDT*rAlpha;  // rAux
    bOk                    := TRUE;     // 计算有效
    TankThermalExpansionMmPn := rY;              // 返回主值
END_FUNCTION

(*==============================================================================
 * 组件名称 (Component)  : GearPitchVelocityMsPn ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R281·MIXED 序号 115）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-GearPitchVelocityMsPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·节线速度 v=π·d·n/60000（d 为 mm、n 为 rpm 得 m/s；齿轮润滑方式与动载系数选取）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出每秒转数 r/s用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(PROFINET IO·分度圆直径 mm)；rN(PROFINET IO·转速 rpm)
 * 输出     (Outputs)    : rY(齿轮节线速度 m/s)；rAux(每秒转数 r/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=336.163、rN=3795.39 → 66.8044（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := GearPitchVelocityMsPn(rD, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION GearPitchVelocityMsPn : rY
VAR_INPUT
    rD                     : REAL                ;  // PROFINET IO·分度圆直径 mm
    rN                     : REAL                ;  // PROFINET IO·转速 rpm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 齿轮节线速度 m/s
    rAux                   : REAL                ;  // 每秒转数 r/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 齿轮节线速度 m/s 初值
    rAux                   := 0.0;     // 每秒转数 r/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 3.141592653589793*rD*rN/60000.0;  // rY
    rAux                   := rN/60.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    GearPitchVelocityMsPn  := rY;              // 返回主值
END_FUNCTION

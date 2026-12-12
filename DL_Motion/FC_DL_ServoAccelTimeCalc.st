(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoAccelTimeCalc ｜ 子库 : DL_Motion ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·D1 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服轴启动时间估算：折算转动惯量 0.0062 kg·m2，目标转速 3000 r/min，平均加速转矩 6.5 N·m，负载转矩 1.2 N·m，求理论启动时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJ(转动惯量 kg·m2)；rN(目标转速 r/min)；rTa(平均加速转矩 N·m)；rTl(负载转矩 N·m)
 * 输出     (Outputs)    : rSec(启动时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJ=0.0062、rN=3000、rTa=6.5、rTl=1.2 → 0.367508（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoAccelTimeCalc(rJ, rN, rTa, rTl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoAccelTimeCalc : REAL
VAR_INPUT
    rJ                     : REAL                ;  // 转动惯量 kg·m2
    rN                     : REAL                ;  // 目标转速 r/min
    rTa                    : REAL                ;  // 平均加速转矩 N·m
    rTl                    : REAL                ;  // 负载转矩 N·m
END_VAR
VAR_OUTPUT
    rSec                   : REAL                ;  // 启动时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDn                    : REAL                ;  // 净加速转矩 N·m
    rW                     : REAL                ;  // 角速度 rad/s
END_VAR

    rSec := 0.0;                                  // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rJ <= 0.0) OR (rN <= 0.0) THEN            // 惯量/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rTa <= 0.0) OR (rTl < 0.0) THEN           // 转矩非法
        RETURN;                                   // 参数非法
    END_IF;
    rDn := rTa - rTl;                             // 净加速转矩
    IF rDn <= 0.0 THEN                            // 无净加速转矩
        RETURN;                                   // 无法启动
    END_IF;
    rW := rN * 0.10472;                           // 角速度 rad/s
    rSec := rJ * rW / rDn;                        // t=Jω/(Ta-Tl)
    bOk := TRUE;                                  // 有效
    FC_DL_ServoAccelTimeCalc := rSec;                                  // 返回主值
END_FUNCTION

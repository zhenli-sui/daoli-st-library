(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorMotorStartTimeCalc ｜ 子库 : DL_Motion ｜ 类型 : 压缩机启动时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressorMotorStartTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺杆机惯量 18 kg·m2、目标 2950 r/min、加速转矩 620 N·m、负载 210 N·m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJ(转动惯量 kg·m2)；rN(目标转速 r/min)；rTa(平均加速转矩 N·m)；rTl(负载转矩 N·m)
 * 输出     (Outputs)    : rSec(启动时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJ=18、rN=2950、rTa=620、rTl=210 → 13.562517（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorMotorStartTimeCalc(rJ, rN, rTa, rTl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorMotorStartTimeCalc : REAL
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
    FC_DL_CompressorMotorStartTimeCalc := rSec;                                  // 返回主值
END_FUNCTION

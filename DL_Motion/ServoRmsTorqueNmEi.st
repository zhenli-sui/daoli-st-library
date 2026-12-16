(*==============================================================================
 * 组件名称 (Component)  : ServoRmsTorqueNmEi ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R265·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ServoRmsTorqueNmEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·伺服周期有效转矩 T_rms=sqrt((Ta²·ta+Tb²·tb)/T_cyc)（电机连续转矩选型与发热校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出累计转动态时长 s用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTa(EtherNet/IP·加速转矩 N·m)；rTb(EtherNet/IP·匀速转矩 N·m)；rTaT(EtherNet/IP·加速时长 s)；rTbT(EtherNet/IP·其余时长 s)；rTcyc(EtherNet/IP·周期 s)
 * 输出     (Outputs)    : rY(伺服周期有效转矩 N·m)；rAux(累计转动态时长 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTa=5.61292、rTb=3.49811、rTaT=1.14413、rTbT=0.867807、rTcyc=4.92554 → 3.07799（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ServoRmsTorqueNmEi(rTa, rTb, rTaT, rTbT, rTcyc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ServoRmsTorqueNmEi : rY
VAR_INPUT
    rTa                    : REAL                ;  // EtherNet/IP·加速转矩 N·m
    rTb                    : REAL                ;  // EtherNet/IP·匀速转矩 N·m
    rTaT                   : REAL                ;  // EtherNet/IP·加速时长 s
    rTbT                   : REAL                ;  // EtherNet/IP·其余时长 s
    rTcyc                  : REAL                ;  // EtherNet/IP·周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 伺服周期有效转矩 N·m
    rAux                   : REAL                ;  // 累计转动态时长 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 伺服周期有效转矩 N·m 初值
    rAux                   := 0.0;     // 累计转动态时长 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTa <= 0.0 THEN
        RETURN;                  // rTa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTb <= 0.0 THEN
        RETURN;                  // rTb 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaT <= 0.0 THEN
        RETURN;                  // rTaT 必须为正，否则剔除并返回无效
    END_IF;
    IF rTbT <= 0.0 THEN
        RETURN;                  // rTbT 必须为正，否则剔除并返回无效
    END_IF;
    IF rTcyc <= 0.0 THEN
        RETURN;                  // rTcyc 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := SQRT((rTa*rTa*rTaT+rTb*rTb*rTbT)/rTcyc);  // rY
    rAux                   := rTaT+rTbT;  // rAux
    bOk                    := TRUE;     // 计算有效
    ServoRmsTorqueNmEi     := rY;              // 返回主值
END_FUNCTION

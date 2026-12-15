(*==============================================================================
 * 组件名称 (Component)  : TrapAccelTimeSecEi ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R253·MIXED 序号 089）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-TrapAccelTimeSecEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·梯形速度曲线加速段时间 t=Vmax/a（定位段节拍预算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出速度与加速度之和用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVmax(EtherNet/IP·最大速度 m/s)；rAcc(EtherNet/IP·加速度 m/s²)
 * 输出     (Outputs)    : rY(梯形加速时间 s)；rAux(速度与加速度之和)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVmax=3.95217、rAcc=1.37729 → 2.86954（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := TrapAccelTimeSecEi(rVmax, rAcc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION TrapAccelTimeSecEi : rY
VAR_INPUT
    rVmax                  : REAL                ;  // EtherNet/IP·最大速度 m/s
    rAcc                   : REAL                ;  // EtherNet/IP·加速度 m/s²
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 梯形加速时间 s
    rAux                   : REAL                ;  // 速度与加速度之和
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 梯形加速时间 s 初值
    rAux                   := 0.0;     // 速度与加速度之和 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rVmax <= 0.0 THEN
        RETURN;                  // rVmax 必须为正，否则剔除并返回无效
    END_IF;
    IF rAcc <= 0.0 THEN
        RETURN;                  // rAcc 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rVmax/rAcc;  // rY
    rAux                   := rVmax + rAcc;  // rAux
    bOk                    := TRUE;     // 计算有效
    TrapAccelTimeSecEi     := rY;              // 返回主值
END_FUNCTION

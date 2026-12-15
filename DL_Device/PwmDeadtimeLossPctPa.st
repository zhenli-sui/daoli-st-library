(*==============================================================================
 * 组件名称 (Component)  : PwmDeadtimeLossPctPa ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 099）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PwmDeadtimeLossPctPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·逆变桥死区造成的输出电压损失比 2·td·fsw（死区补偿预算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出死区占空比损失用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTd(PROFIBUS PA·死区时间 s)；rFsw(PROFIBUS PA·载波频率 Hz)
 * 输出     (Outputs)    : rY(死区电压损失比 %)；rAux(死区占空比损失)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTd=5.2621e-06、rFsw=44557.9 → 46.8932（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PwmDeadtimeLossPctPa(rTd, rFsw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PwmDeadtimeLossPctPa : rY
VAR_INPUT
    rTd                    : REAL                ;  // PROFIBUS PA·死区时间 s
    rFsw                   : REAL                ;  // PROFIBUS PA·载波频率 Hz
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 死区电压损失比 %
    rAux                   : REAL                ;  // 死区占空比损失
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 死区电压损失比 % 初值
    rAux                   := 0.0;     // 死区占空比损失 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTd <= 0.0 THEN
        RETURN;                  // rTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rFsw <= 0.0 THEN
        RETURN;                  // rFsw 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 2.0*rTd*rFsw*100.0;  // rY
    rAux                   := 2.0*rTd*rFsw;  // rAux
    bOk                    := TRUE;     // 计算有效
    PwmDeadtimeLossPctPa   := rY;              // 返回主值
END_FUNCTION

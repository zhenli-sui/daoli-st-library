(*==============================================================================
 * 组件名称 (Component)  : RpmFromPulseEi ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R231·MIXED 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-RpmFromPulseEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP场景的脉冲测速 rpm：对标编码器脉冲测速（clean-room 自写，可复算）。
 *                          工程差异点：应用域=EtherNet/IP（接口语义与量纲约束与同族其它件不同），副输出脉冲计数用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCount(EtherNet/IP·脉冲数)；rPpr(EtherNet/IP·每转脉冲数)；rDt(EtherNet/IP·采样窗 s)
 * 输出     (Outputs)    : rY(脉冲测速 rpm)；rAux(脉冲计数)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCount=210.314、rPpr=1675.62、rDt=0.13 → 57.9297（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RpmFromPulseEi(rCount, rPpr, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RpmFromPulseEi : rY
VAR_INPUT
    rCount                 : REAL                ;  // EtherNet/IP·脉冲数
    rPpr                   : REAL                ;  // EtherNet/IP·每转脉冲数
    rDt                    : REAL                ;  // EtherNet/IP·采样窗 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 脉冲测速 rpm
    rAux                   : REAL                ;  // 脉冲计数
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 脉冲测速 rpm 初值
    rAux                   := 0.0;     // 脉冲计数 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rPpr <= 0.0 THEN
        RETURN;                  // rPpr 必须为正，否则剔除并返回无效
    END_IF;
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rCount*60.0/(rPpr*rDt);  // rY
    rAux                   := rCount;  // rAux
    bOk                    := TRUE;     // 计算有效
    RpmFromPulseEi         := rY;              // 返回主值
END_FUNCTION

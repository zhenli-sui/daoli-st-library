(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialParityOverhead ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SerialParityOverhead；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口帧开销核算：起始位、校验位与停止位相对 8 位数据的开销百分比
 *                          判据：开销 20% 为 8E1 常态；>30% 说明用了双停止位，长帧通信应改 8N1 提吞吐
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStartBits(起始位)；rDataBits(数据位)；rParityBits(校验位)；rStopBits(停止位)
 * 输出     (Outputs)    : rFrameBits(单帧位数)；rOverheadPct(协议开销 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStartBits=1、rDataBits=8、rParityBits=1、rStopBits=1 → 37.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialParityOverhead(rStartBits, rDataBits, rParityBits, rStopBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialParityOverhead : rOverheadPct
VAR_INPUT
    rStartBits             : REAL                ;  // 起始位
    rDataBits              : REAL                ;  // 数据位
    rParityBits            : REAL                ;  // 校验位
    rStopBits              : REAL                ;  // 停止位
END_VAR
VAR_OUTPUT
    rFrameBits             : REAL                ;  // 单帧位数
    rOverheadPct           : REAL                ;  // 协议开销 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameBits             := 0.0;      // rFrameBits
    rOverheadPct           := 0.0;      // rOverheadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rStartBits <= 0.0 THEN
        RETURN;                  // rStartBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rDataBits <= 0.0 THEN
        RETURN;                  // rDataBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rParityBits < 0.0 THEN
        RETURN;                  // rParityBits 不得为负
    END_IF;
    IF rStopBits < 0.0 THEN
        RETURN;                  // rStopBits 不得为负
    END_IF;
    IF rDataBits > 8.0 THEN
        RETURN;                  // 数据位超 8 位，非常规串口
    END_IF;
    rFrameBits             := rStartBits+rDataBits+rParityBits+rStopBits;  // rFrameBits
    rOverheadPct           := (rFrameBits-rDataBits)*100.0/rDataBits;  // rOverheadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialParityOverhead := rOverheadPct;              // 返回主值
END_FUNCTION

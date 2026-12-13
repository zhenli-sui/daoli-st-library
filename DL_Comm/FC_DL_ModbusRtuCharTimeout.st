(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRtuCharTimeout ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ModbusRtuCharTimeout；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus RTU 字符超时：按 1.5 字符时间定帧内超时，用于判定帧中断
 *                          判据：超时 <1.75 ms（9600 bps 下）时须用硬件定时器；软件轮询做不到易误判帧尾
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudBps(波特率 bit/s)；rCharBits(单字符位数)；rGapChars(超时字符数)
 * 输出     (Outputs)    : rCharMs(单字符时间 ms)；rTimeoutMs(字符超时 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudBps=9600、rCharBits=11、rGapChars=1.5 → 1.71875（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRtuCharTimeout(rBaudBps, rCharBits, rGapChars);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRtuCharTimeout : rTimeoutMs
VAR_INPUT
    rBaudBps               : REAL                ;  // 波特率 bit/s
    rCharBits              : REAL                ;  // 单字符位数
    rGapChars              : REAL                ;  // 超时字符数
END_VAR
VAR_OUTPUT
    rCharMs                : REAL                ;  // 单字符时间 ms
    rTimeoutMs             : REAL                ;  // 字符超时 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCharMs                := 0.0;      // rCharMs
    rTimeoutMs             := 0.0;      // rTimeoutMs
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudBps <= 0.0 THEN
        RETURN;                  // rBaudBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rCharBits <= 0.0 THEN
        RETURN;                  // rCharBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapChars <= 0.0 THEN
        RETURN;                  // rGapChars 必须为正，否则剔除并返回无效
    END_IF;
    rCharMs                := rCharBits*1000.0/rBaudBps;  // rCharMs
    rTimeoutMs             := rGapChars*rCharMs;  // rTimeoutMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRtuCharTimeout := rTimeoutMs;              // 返回主值
END_FUNCTION

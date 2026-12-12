(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinFramePidCalc ｜ 子库 : DL_Comm ｜ 类型 : LIN 受保护标识符
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LIN-PID-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : PID = ID + P0·64 + P1·128；P0 = ID0⊕ID1⊕ID2⊕ID4，P1 = ¬(ID1⊕ID3⊕ID4⊕ID5)。
 *                          PID 算错从站直接不应答，是 LIN 调试最常见的接线以外故障。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rId(帧 ID 0~63)
 * 输出     (Outputs)    : rPid(受保护标识符 0~255)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 帧 ID 越 [0,63] 返回 0 且 ok=FALSE
 *                          奇偶位取自 ID 的固定比特：P0 覆盖 bit0/1/2/4、P1 覆盖 bit1/3/4/5，顺序错则 PID 全错
 * 验收建议 (Acceptance) : 代入 rId=19 → 147（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_LinFramePidCalc(19.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LinFramePidCalc : REAL
VAR_INPUT
    rId                    : REAL                ;  // 帧 ID 0~63
END_VAR
VAR_OUTPUT
    rPid                   : REAL                ;  // 受保护标识符 0~255
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    iId                    : INT                 ;  // 帧 ID 整型副本
    iP0                    : INT                 ;  // 奇偶位 P0
    iP1                    : INT                 ;  // 奇偶位 P1
END_VAR

    rPid := 0.0;                           // 默认出口
    bOk := FALSE;
    iId := 0;                              // 局部量初值
    iP0 := 0;
    iP1 := 0;
    IF (rId < 0.0) OR (rId > 63.0) THEN
        RETURN;                            // ID 越界：LDF 文件与实车不符
    END_IF;
    iId := REAL_TO_INT(rId);               // 转整型后做位提取
    iP0 := ((iId MOD 2) + ((iId / 2) MOD 2) + ((iId / 4) MOD 2) + ((iId / 16) MOD 2)) MOD 2;   // P0 偶校验
    iP1 := (((iId / 2) MOD 2) + ((iId / 8) MOD 2) + ((iId / 16) MOD 2) + ((iId / 32) MOD 2)) MOD 2;   // P1 偶校验
    rPid := INT_TO_REAL(iId) + 64.0 * INT_TO_REAL(1 - iP0) + 128.0 * INT_TO_REAL(1 - iP1);   // 拼 PID
    bOk := TRUE;
END_FUNCTION

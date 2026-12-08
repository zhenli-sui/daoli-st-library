(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1587FrameMidDecode
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   SAE J1587 报文标识（MID）归类与 J1708 校验。
 *   按 MID 区段映射到动力/传动/制动/车身/仪表/辅助/诊断七个子系统，
 *   并校验字节和模 256 是否为零。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1587 报文标识分配惯例与 J1708 校验和（字节和 mod 256 = 0）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : MID 0..255；字节 0..255
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nMid              : INT ｜ 报文标识 MID
// [IN] nPid              : INT ｜ 参数标识 PID
// [IN] nB1               : INT ｜ 数据字节1
// [IN] nB2               : INT ｜ 数据字节2
// [OUT] nSystem           : INT ｜ 子系统码 1..7，0 未知
// [OUT] bCsumOk           : BOOL ｜ 校验和正确
// 计算口径 / formula: MID128-139 动力；140-149 传动；150-159 制动；160-169 车身；170-179 仪表；180-189 辅助；190-199 诊断
// 调用示例 / usage:
//   nSys := FC_DL_J1587FrameMidDecode(128, 190, nB1, nB2, bCs);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1587FrameMidDecode : INT
VAR_INPUT
        nMid : INT ;  // MID
        nPid : INT ;  // PID
        nB1  : INT ;  // 数据字节1
        nB2  : INT ;  // 数据字节2

END_VAR
VAR_OUTPUT
        nSystem : INT  ;  // 子系统码
        bCsumOk : BOOL ;  // 校验和正确

END_VAR
VAR
        nSum : INT ;  // 字节和
END_VAR
        nSystem := 0;
        bCsumOk := FALSE;
        IF (nMid < 0) OR (nMid > 255) THEN
            FC_DL_J1587FrameMidDecode := 0;
            RETURN;
        END_IF;
        IF (nPid < 0) OR (nPid > 255) THEN
            FC_DL_J1587FrameMidDecode := 0;
            RETURN;
        END_IF;
        IF (nMid >= 128) AND (nMid <= 139) THEN
            nSystem := 1;
        ELSIF (nMid >= 140) AND (nMid <= 149) THEN
            nSystem := 2;
        ELSIF (nMid >= 150) AND (nMid <= 159) THEN
            nSystem := 3;
        ELSIF (nMid >= 160) AND (nMid <= 169) THEN
            nSystem := 4;
        ELSIF (nMid >= 170) AND (nMid <= 179) THEN
            nSystem := 5;
        ELSIF (nMid >= 180) AND (nMid <= 189) THEN
            nSystem := 6;
        ELSIF (nMid >= 190) AND (nMid <= 199) THEN
            nSystem := 7;
        END_IF;
        (* J1708 校验：MID+PID+数据+校验字节之和为 256 的整数倍 *)
        nSum := nMid + nPid + nB1 + nB2;
        bCsumOk := (nSum MOD 256) = 0;
        FC_DL_J1587FrameMidDecode := nSystem;
END_FUNCTION

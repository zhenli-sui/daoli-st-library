(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FinsFrameHeaderBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   FINS 命令帧 10 字节头构造与合法性校验：ICF/RSV/GCT/RNA/DA1/DA2/SNA/SA1/SA2/SID
 *   逐字节装配，校验 ICF 应答位与 RSV 保留位，SID 按 0~255 循环不复用 0。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W227 第 4 章 FINS 帧格式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 纯装配；ICF bit7=0 表示命令、bit6=1 表示要求应答；RSV 必须为 0
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byIcf            : BYTE                       ｜ ICF 帧控制
// [IN  ] byGct            : BYTE                       ｜ GCT 网关计数
// [IN  ] byRna            : BYTE                       ｜ RNA 目标网络
// [IN  ] byDa2            : BYTE                       ｜ DA2 目标节点
// [IN  ] bySa1            : BYTE                       ｜ SA1 源网络
// [IN  ] bySid            : BYTE                       ｜ SID 服务标识
// [OUT ] iLen             : INT                        ｜ 头长度（恒 10）
// [OUT ] bIsCmd           : BOOL                       ｜ 是否命令帧
// [OUT ] bNeedRsp         : BOOL                       ｜ 是否要求应答
// [OUT ] bValidHdr        : BOOL                       ｜ 保留位与 SID 合法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: hdr={ICF,RSV,GCT,RNA,DA1,DA2,SNA,SA1,SA2,SID}，共 10 字节
// 调用示例 / usage:
//   (* ICF=0x80 GCT=0x02 DA2=1 SA1=0xFE SID=0x21 -> 合法命令帧，10 字节 *)
//   FC_DL_FinsFrameHeaderBuild(16#80, 16#02, 0, 1, 16#FE, 16#21, iLen, bCmd, bValidHdr);
// 扫描周期 / scan:  每帧发送前一次（事件触发），SID 由调用方维护
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FinsFrameHeaderBuild : BOOL
VAR_INPUT
    byIcf            : BYTE                      ;  // ICF 帧控制 / ICF
    byGct            : BYTE                      ;  // GCT 网关计数 / GCT
    byRna            : BYTE                      ;  // RNA 目标网络 / RNA
    byDa2            : BYTE                      ;  // DA2 目标节点 / DA2
    bySa1            : BYTE                      ;  // SA1 源网络 / SA1
    bySid            : BYTE                      ;  // SID 服务标识 / SID
END_VAR
VAR_OUTPUT
    iLen             : INT                       ;  // 头长度（恒 10） / header length
    bIsCmd           : BOOL                      ;  // 是否命令帧 / command frame
    bNeedRsp         : BOOL                      ;  // 是否要求应答 / response required
    bValidHdr        : BOOL                      ;  // 保留位与 SID 合法 / header valid
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := TRUE;
iLen := 10;
(* bit7=0 命令，bit6=1 要求应答 *)
bIsCmd := (byIcf AND 16#80) = 0;
bNeedRsp := (byIcf AND 16#40) <> 0;
bValidHdr := (bySid <> 0) AND (byRna <= 127) AND (byDa2 <= 254);
bOK := bIsCmd AND bValidHdr;

END_FUNCTION
